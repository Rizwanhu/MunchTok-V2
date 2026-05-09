-- Optional columns for structured menu search (cuisine filter, popularity sort).
-- Safe to run once in Supabase SQL editor. If columns already exist, skip or adjust.

alter table public.dishes
  add column if not exists cuisine text;

alter table public.dishes
  add column if not exists popularity_score integer not null default 0;

create index if not exists dishes_popularity_score_idx on public.dishes (popularity_score desc);

comment on column public.dishes.cuisine is 'Optional cuisine label for SQL filters (e.g. Japanese, Italian).';
comment on column public.dishes.popularity_score is 'Higher = more popular; used when user asks for trending/popular items.';
