-- Backfill public.users for accounts that only exist in auth.users (fixes orders FK).
insert into public.users (id, name, role)
select
  au.id,
  coalesce(
    nullif(trim(au.raw_user_meta_data->>'name'), ''),
    split_part(au.email, '@', 1),
    'User'
  ),
  coalesce(nullif(trim(au.raw_user_meta_data->>'role'), ''), 'customer')
from auth.users au
where not exists (select 1 from public.users u where u.id = au.id);

-- Allow authenticated users to create their own public.users row (orders FK).
do $$
begin
  if not exists (
    select 1 from pg_policies
    where schemaname = 'public' and tablename = 'users' and policyname = 'users_insert_own'
  ) then
    create policy "users_insert_own"
    on public.users
    for insert
    to authenticated
    with check (id = auth.uid());
  end if;
end $$;

-- Reviews: read for authenticated; customers can insert their own review.
alter table public.reviews enable row level security;

do $$
begin
  if not exists (
    select 1 from pg_policies
    where schemaname = 'public' and tablename = 'reviews' and policyname = 'reviews_select_authenticated'
  ) then
    create policy "reviews_select_authenticated"
    on public.reviews
    for select
    to authenticated
    using (true);
  end if;

  if not exists (
    select 1 from pg_policies
    where schemaname = 'public' and tablename = 'reviews' and policyname = 'reviews_insert_own'
  ) then
    create policy "reviews_insert_own"
    on public.reviews
    for insert
    to authenticated
    with check (customer_id = auth.uid());
  end if;
end $$;
