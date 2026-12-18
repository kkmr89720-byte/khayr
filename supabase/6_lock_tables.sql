drop policy if exists "Allow public insert" on public.app_state;
drop policy if exists "Allow public update" on public.app_state;
revoke all on public.app_state   from anon, authenticated;
revoke all on public.app_secrets from anon, authenticated;
