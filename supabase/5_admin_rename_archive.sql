create or replace function public.admin_rename_archive(p_pass_hash text, p_old text, p_new text) returns jsonb language plpgsql security definer set search_path = public as $fn$
declare
  r record;
  s jsonb;
  v_students jsonb;
  v_months jsonb;
  v_new text := trim(coalesce(p_new, ''));
begin
  if not public.verify_director_password(p_pass_hash) then
    raise exception 'Unauthorized director';
  end if;
  if v_new = '' or char_length(v_new) > 80 then
    raise exception 'Invalid label';
  end if;
  for r in
    select id, data from public.app_state where id like 'circle\_%' for update
  loop
    v_students := '[]'::jsonb;
    for s in
      select value from jsonb_array_elements(coalesce(r.data->'students', '[]'::jsonb))
    loop
      select coalesce(jsonb_object_agg(
               k,
               case when v->>'archived' = 'true' and v->>'label' = p_old
                    then v || jsonb_build_object('label', v_new)
                    else v end), '{}'::jsonb)
        into v_months
        from jsonb_each(coalesce(s->'months', '{}'::jsonb)) as e(k, v);
      s := jsonb_set(s, '{months}', v_months);
      v_students := v_students || jsonb_build_array(s);
    end loop;
    update public.app_state
       set data = jsonb_set(r.data, '{students}', v_students), updated_at = now()
     where id = r.id;
  end loop;
  return jsonb_build_object('ok', true);
end;
$fn$;
