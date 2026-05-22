-- Add FCM token storage for push notifications.
alter table public.users
add column if not exists fcm_token text;

create index if not exists users_fcm_token_idx
on public.users (fcm_token)
where fcm_token is not null;

-- Ensure authenticated users can update their own row (including fcm_token).
alter table public.users enable row level security;

do $$
begin
  if not exists (
    select 1
    from pg_policies
    where schemaname = 'public'
      and tablename = 'users'
      and policyname = 'users_update_own'
  ) then
    create policy "users_update_own"
    on public.users
    for update
    to authenticated
    using (id = auth.uid())
    with check (id = auth.uid());
  end if;
end $$;
