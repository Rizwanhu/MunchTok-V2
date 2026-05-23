-- Ensure promo_codes has every column the Flutter app uses.
-- Run this in Supabase SQL Editor, then reload the API schema cache
-- (Settings → API → Reload schema, or wait ~1 min).

create table if not exists public.promo_codes (
  id uuid primary key default gen_random_uuid(),
  code text,
  discount_percent int4,
  discount_amount numeric,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

alter table public.promo_codes
  add column if not exists code text,
  add column if not exists discount_percent int4,
  add column if not exists discount_amount numeric,
  add column if not exists is_active boolean not null default true,
  add column if not exists created_at timestamptz not null default now(),
  add column if not exists dish_id uuid references public.dishes(id) on delete cascade,
  add column if not exists restaurant_id uuid references public.restaurants(id) on delete cascade,
  add column if not exists free_delivery boolean not null default false,
  add column if not exists ends_at timestamptz;

create index if not exists promo_codes_dish_id_idx on public.promo_codes (dish_id);

-- Full unique constraint (PostgREST upsert / one promo row per dish).
alter table public.promo_codes
  drop constraint if exists promo_codes_dish_id_key;
alter table public.promo_codes
  add constraint promo_codes_dish_id_key unique (dish_id);

alter table public.promo_codes enable row level security;

drop policy if exists "promo_codes_select_public" on public.promo_codes;
create policy "promo_codes_select_public"
on public.promo_codes for select
using (
  (
    is_active = true
    and (ends_at is null or ends_at > now())
  )
  or exists (
    select 1
    from public.dishes d
    join public.restaurants r on r.id = d.restaurant_id
    where d.id = promo_codes.dish_id
      and r.owner_id = auth.uid()
  )
);

drop policy if exists "promo_codes_insert_owner" on public.promo_codes;
create policy "promo_codes_insert_owner"
on public.promo_codes for insert
to authenticated
with check (
  exists (
    select 1
    from public.dishes d
    join public.restaurants r on r.id = d.restaurant_id
    where d.id = promo_codes.dish_id
      and r.id = promo_codes.restaurant_id
      and r.owner_id = auth.uid()
  )
);

drop policy if exists "promo_codes_update_owner" on public.promo_codes;
create policy "promo_codes_update_owner"
on public.promo_codes for update
to authenticated
using (
  exists (
    select 1
    from public.dishes d
    join public.restaurants r on r.id = d.restaurant_id
    where d.id = promo_codes.dish_id
      and r.owner_id = auth.uid()
  )
)
with check (
  exists (
    select 1
    from public.dishes d
    join public.restaurants r on r.id = d.restaurant_id
    where d.id = promo_codes.dish_id
      and r.owner_id = auth.uid()
  )
);

drop policy if exists "promo_codes_delete_owner" on public.promo_codes;
create policy "promo_codes_delete_owner"
on public.promo_codes for delete
to authenticated
using (
  exists (
    select 1
    from public.dishes d
    join public.restaurants r on r.id = d.restaurant_id
    where d.id = promo_codes.dish_id
      and r.owner_id = auth.uid()
  )
);

-- Refresh PostgREST schema cache after column changes.
notify pgrst, 'reload schema';
