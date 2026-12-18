create or replace function public.admin_save_state(p_pass_hash text, p_row_id text, p_data jsonb) returns jsonb language plpgsql security definer set search_path = public as $fn$
declare
  v_clean jsonb;
  v_old   jsonb;
begin
  if not public.verify_director_password(p_pass_hash) then
    raise exception 'Unauthorized director';
  end if;
  if p_row_id <> 'meta_v12' and p_row_id !~ '^circle_[A-Za-z0-9_-]{1,64}$' then
    raise exception 'Invalid row id';
  end if;
  if p_data is null or jsonb_typeof(p_data) <> 'object' then
    raise exception 'Invalid data';
  end if;
  if octet_length(p_data::text) > 1000000 then
    raise exception 'Data too large';
  end if;

  if p_row_id like 'circle\_%' then
    v_clean := p_data - 'password';
    select data into v_old from public.app_state where id = p_row_id;
    v_clean := jsonb_set(v_clean, '{students}',
                         coalesce(v_old->'students', '[]'::jsonb));
  else
    v_clean := p_data;
  end if;

  insert into public.app_state (id, data, updated_at)
  values (p_row_id, v_clean, now())
  on conflict (id) do update
    set data = excluded.data, updated_at = now();
  return jsonb_build_object('ok', true, 'id', p_row_id);
end;
$fn$;
