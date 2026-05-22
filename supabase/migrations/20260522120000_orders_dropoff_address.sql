-- Optional human-readable delivery address (map still uses lat/lng).
alter table public.orders
add column if not exists dropoff_address text;
