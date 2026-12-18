create or replace function public.admin_archive_month(p_pass_hash text, p_label text, p_reset boolean default true) returns jsonb language plpgsql security definer set search_path = public as $fn$
declare
  r record;
  s jsonb;
  v_students jsonb;
  v_months jsonb;
  v_ak text;
  v_active jsonb;
  v_label text;
  v_key text;
  v_circles int := 0;
  v_stu int := 0;
begin
  if not public.verify_director_password(p_pass_hash) then
    raise exception 'Unauthorized director';
  end if;
  v_label := coalesce(nullif(trim(p_label), ''), to_char(now(), 'YYYY-MM'));
  v_key := 'arch_' || to_char(clock_timestamp(), 'YYYYMMDDHH24MISSMS');

  for r in
    select id, data from public.app_state where id like 'circle\_%' for update
  loop
    v_students := '[]'::jsonb;
    for s in
      select value from jsonb_array_elements(coalesce(r.data->'students', '[]'::jsonb))
    loop
      v_months := coalesce(s->'months', '{}'::jsonb);
      v_ak := s->>'activeMonthKey';
      if v_ak is not null and v_months ? v_ak
         and jsonb_typeof(v_months->v_ak) = 'object' then
        v_active := v_months->v_ak;
        v_months := v_months || jsonb_build_object(
          v_key,
          v_active || jsonb_build_object('key', v_key, 'label', v_label, 'archived', true));
        if p_reset then
          v_months := v_months || jsonb_build_object(
            v_ak,
            jsonb_build_object(
              'key', v_ak,
              'label', coalesce(v_active->>'label', v_ak),
              'archived', false,
              'daysCount', coalesce(v_active->'daysCount', '12'::jsonb),
              'attendance', '{}'::jsonb,
              'tasmi', '{}'::jsonb));
        end if;
        s := jsonb_set(s, '{months}', v_months);
        v_stu := v_stu + 1;
      end if;
      v_students := v_students || jsonb_build_array(s);
    end loop;

    update public.app_state
       set data = jsonb_set(r.data, '{students}', v_students), updated_at = now()
     where id = r.id;
    v_circles := v_circles + 1;
  end loop;

  return jsonb_build_object('ok', true, 'circles', v_circles,
                            'students', v_stu, 'key', v_key);
end;
$fn$;
