-- Row Level Security so owners can create/read/update their restaurant and manage dishes,
-- while customers (and anon) can still read dishes for the feed.
--
-- Apply after `public.restaurants` and `public.dishes` exist with:
--   restaurants(id, owner_id, name, lat, lng, ...)
--   dishes(..., restaurant_id references restaurants)

-- ---------- restaurants ----------
alter table public.restaurants enable row level security;

-- Public read so customer queries can embed `restaurants(...)` on dishes (feed, search).
drop policy if exists "restaurants_select_own" on public.restaurants;
drop policy if exists "restaurants_select_public" on public.restaurants;
create policy "restaurants_select_public"
on public.restaurants for select
using (true);

drop policy if exists "restaurants_insert_own" on public.restaurants;
create policy "restaurants_insert_own"
on public.restaurants for insert
to authenticated
with check (owner_id = auth.uid());

drop policy if exists "restaurants_update_own" on public.restaurants;
create policy "restaurants_update_own"
on public.restaurants for update
to authenticated
using (owner_id = auth.uid())
with check (owner_id = auth.uid());

-- ---------- dishes ----------
alter table public.dishes enable row level security;

drop policy if exists "dishes_select_public" on public.dishes;
create policy "dishes_select_public"
on public.dishes for select
using (true);

drop policy if exists "dishes_insert_owner" on public.dishes;
create policy "dishes_insert_owner"
on public.dishes for insert
to authenticated
with check (
  exists (
    select 1
    from public.restaurants r
    where r.id = dishes.restaurant_id
      and r.owner_id = auth.uid()
  )
);

drop policy if exists "dishes_update_owner" on public.dishes;
create policy "dishes_update_owner"
on public.dishes for update
to authenticated
using (
  exists (
    select 1
    from public.restaurants r
    where r.id = dishes.restaurant_id
      and r.owner_id = auth.uid()
  )
)
with check (
  exists (
    select 1
    from public.restaurants r
    where r.id = dishes.restaurant_id
      and r.owner_id = auth.uid()
  )
);

drop policy if exists "dishes_delete_owner" on public.dishes;
create policy "dishes_delete_owner"
on public.dishes for delete
to authenticated
using (
  exists (
    select 1
    from public.restaurants r
    where r.id = dishes.restaurant_id
      and r.owner_id = auth.uid()
  )
);
