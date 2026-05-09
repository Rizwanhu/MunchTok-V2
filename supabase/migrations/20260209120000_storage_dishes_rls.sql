-- Dish media uploads (owner_add_dish_screen → OwnerMenuService.uploadDishMedia)
-- Bucket: `dishes`, object path: `{restaurant_id}/{filename}`
--
-- Run this in Supabase SQL Editor (or apply via CLI) if uploads return:
-- StorageException: new row violates row-level security policy (403)
--
-- If 403 persists, the INSERT policy subquery must see your restaurant row.
-- Ensure `public.restaurants` has a SELECT policy for owners, for example:
--   create policy "restaurants_select_own"
--   on public.restaurants for select to authenticated
--   using (owner_id = auth.uid());

-- 1) Ensure bucket exists (public URLs use getPublicUrl; bucket can stay public for reads)
insert into storage.buckets (id, name, public)
values ('dishes', 'dishes', true)
on conflict (id) do update set public = excluded.public;

-- 2) Policies on storage.objects
-- Drop if you re-run this migration during iteration
drop policy if exists "dishes_select_public" on storage.objects;
drop policy if exists "dishes_insert_owner" on storage.objects;
drop policy if exists "dishes_update_owner" on storage.objects;
drop policy if exists "dishes_delete_owner" on storage.objects;

-- Public read (feed / dish detail use public URLs)
create policy "dishes_select_public"
on storage.objects for select
to public
using (bucket_id = 'dishes');

-- Owners may upload only under folders named after their restaurant id
create policy "dishes_insert_owner"
on storage.objects for insert
to authenticated
with check (
  bucket_id = 'dishes'
  and split_part(name, '/', 1) in (
    select r.id::text
    from public.restaurants r
    where r.owner_id = auth.uid()
  )
);

create policy "dishes_update_owner"
on storage.objects for update
to authenticated
using (
  bucket_id = 'dishes'
  and split_part(name, '/', 1) in (
    select r.id::text
    from public.restaurants r
    where r.owner_id = auth.uid()
  )
)
with check (
  bucket_id = 'dishes'
  and split_part(name, '/', 1) in (
    select r.id::text
    from public.restaurants r
    where r.owner_id = auth.uid()
  )
);

create policy "dishes_delete_owner"
on storage.objects for delete
to authenticated
using (
  bucket_id = 'dishes'
  and split_part(name, '/', 1) in (
    select r.id::text
    from public.restaurants r
    where r.owner_id = auth.uid()
  )
);
