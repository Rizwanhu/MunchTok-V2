-- Per-dish delivery fee set by the restaurant owner (0 = free delivery on feed).
alter table public.dishes
add column if not exists delivery_fee numeric not null default 0;

comment on column public.dishes.delivery_fee is 'Delivery charge for this dish; 0 shows as free delivery to customers.';
