create or replace function public.admin_adjust_points(p_pass_hash text, p_circle_id text, p_student_id text, p_delta integer, p_reason text) returns jsonb language plpgsql security definer set search_path = public as $fn$
declare
  v_row_id text := 'circle_' || p_circle_id;
  v_data jsonb;
  v_students jsonb := '[]'::jsonb;
  s jsonb;
  v_found boolean := false;
  v_points int := 0;
  v_reason text := left(trim(coalesce(p_reason, '')), 120);
begin
  if not public.verify_director_password(p_pass_hash) then
    raise exception 'Unauthorized director';
  end if;
  if p_circle_id !~ '^[A-Za-z0-9_-]{1,64}$' then
    raise exception 'Invalid circle';
  end if;
  if p_delta is null or p_delta = 0 or abs(p_delta) > 1000 then
    raise exception 'Invalid delta';
  end if;
  if v_reason = '' then
    v_reason := case when p_delta >= 0 then 'مكافأة نقاط' else 'خصم نقاط' end;
  end if;

  select data into v_data from public.app_state where id = v_row_id for update;
  if v_data is null then
    raise exception 'Circle not found';
  end if;

  for s in
    select value from jsonb_array_elements(coalesce(v_data->'students', '[]'::jsonb))
  loop
    if s->>'id' = p_student_id then
      v_found := true;
      v_points := greatest(0, floor(coalesce((s->>'points')::numeric, 0))::int + p_delta);
      s := jsonb_set(s, '{points}', to_jsonb(v_points));
      s := jsonb_set(
        s, '{pointsHistory}',
        coalesce(s->'pointsHistory', '[]'::jsonb)
          || jsonb_build_array(jsonb_build_object(
               'delta', p_delta,
               'reason', v_reason,
               'date', to_char(now(), 'YYYY-MM-DD'))));
    end if;
    v_students := v_students || jsonb_build_array(s);
  end loop;

  if not v_found then
    raise exception 'Student not found';
  end if;

  update public.app_state
     set data = jsonb_set(v_data, '{students}', v_students), updated_at = now()
   where id = v_row_id;

  return jsonb_build_object('ok', true, 'points', v_points);
end;
$fn$;
