create or replace function public.admin_import_archive(p_pass_hash text, p_label text, p_records jsonb) returns jsonb language plpgsql security definer set search_path = public as $fn$
declare
  r record;
  s jsonb;
  rec jsonb;
  v_students jsonb;
  v_months jsonb;
  v_ids jsonb := '{}'::jsonb;
  v_names jsonb := '{}'::jsonb;
  v_label text;
  v_key text;
  v_stamp text := to_char(clock_timestamp(), 'YYYYMMDDHH24MISSMS');
  v_matched int := 0;
  v_total int;
  v_n int := 0;
begin
  if not public.verify_director_password(p_pass_hash) then
    raise exception 'Unauthorized director';
  end if;
  if p_records is null or jsonb_typeof(p_records) <> 'array' then
    raise exception 'Invalid records';
  end if;
  if octet_length(p_records::text) > 5000000 then
    raise exception 'Data too large';
  end if;
  v_label := coalesce(nullif(trim(p_label), ''), to_char(now(), 'YYYY-MM'));
  v_total := jsonb_array_length(p_records);

  for r in
    select id, data from public.app_state where id like 'circle\_%' for update
  loop
    for s in
      select value from jsonb_array_elements(coalesce(r.data->'students', '[]'::jsonb))
    loop
      v_ids := v_ids || jsonb_build_object(coalesce(s->>'id', ''), true);
      v_names := v_names || jsonb_build_object(
        coalesce(s->>'name', ''),
        coalesce((v_names->>coalesce(s->>'name', ''))::int, 0) + 1);
    end loop;
  end loop;

  for r in
    select id, data from public.app_state where id like 'circle\_%' for update
  loop
    v_students := '[]'::jsonb;
    for s in
      select value from jsonb_array_elements(coalesce(r.data->'students', '[]'::jsonb))
    loop
      select value into rec
        from jsonb_array_elements(p_records)
       where jsonb_typeof(value) = 'object'
         and jsonb_typeof(value->'month') = 'object'
         and (value->>'studentId' = s->>'id'
              or (not (v_ids ? coalesce(value->>'studentId', ''))
                  and value->>'studentName' = s->>'name'
                  and (v_names->>(s->>'name'))::int = 1))
       limit 1;
      if rec is not null then
        v_n := v_n + 1;
        v_key := 'arch_imp_' || v_stamp || '_' || v_n;
        select coalesce(jsonb_object_agg(k, v), '{}'::jsonb) into v_months
          from jsonb_each(coalesce(s->'months', '{}'::jsonb)) as e(k, v)
         where not (v->>'archived' = 'true' and v->>'label' = v_label);
        v_months := v_months || jsonb_build_object(
          v_key,
          (rec->'month') || jsonb_build_object('key', v_key, 'label', v_label, 'archived', true));
        s := jsonb_set(s, '{months}', v_months);
        v_matched := v_matched + 1;
      end if;
      v_students := v_students || jsonb_build_array(s);
    end loop;

    update public.app_state
       set data = jsonb_set(r.data, '{students}', v_students), updated_at = now()
     where id = r.id;
  end loop;

  return jsonb_build_object('ok', true, 'matched', v_matched,
                            'total', v_total, 'skipped', v_total - v_matched);
end;
$fn$;
