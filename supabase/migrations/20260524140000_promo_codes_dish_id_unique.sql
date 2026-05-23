-- PostgREST upsert needs a full UNIQUE constraint, not a partial index.
-- Safe to run even if you already ran the columns fix migration.

drop index if exists public.promo_codes_dish_id_unique;

-- Keep one row per dish before adding unique constraint (ignore if none duplicate).
delete from public.promo_codes a
using public.promo_codes b
where a.dish_id is not null
  and a.dish_id = b.dish_id
  and a.id < b.id;

alter table public.promo_codes
  drop constraint if exists promo_codes_dish_id_key;

alter table public.promo_codes
  add constraint promo_codes_dish_id_key unique (dish_id);

notify pgrst, 'reload schema';
