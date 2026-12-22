-- 04 07 2026: new corrected_price column (manual price correction if IKEA changes it).
-- It sits next to the other two price columns: real_price, charged_price, corrected_price.
-- Since Postgres cannot reorder columns, the table is rebuilt, but COPYING the current
-- data (through a temporary table), so NO manual edit from the Table Editor is lost.
-- corrected_price starts as null (no correction). The site reads it and, if it has a value, shows
-- the new price in red, the previous one struck through and a notice "Ce prix a ete mis a jour".

create temp table products_backup as select * from public.products;

drop table public.products cascade;

create table public.products (
  id                   text primary key,
  category             text,
  real_price           numeric not null,          -- real IKEA France price
  charged_price        numeric,                    -- charged price (override); null => the site computes it
  corrected_price      numeric,                    -- manual correction if IKEA changes the price; null => no correction
  active               boolean not null default true,
  livraison            boolean,
  velizy_availability  text,                       -- units at Velizy (285), or 'Not sold'
  thiais_availability  text,                       -- units at Thiais (432), or 'Not sold'
  evry_availability    text,                       -- units at Evry-Villabe (082), or 'Not sold'
  ikea_url             text,
  updated_at           timestamptz not null default now(),
  constraint products_real_price_nonneg      check (real_price >= 0),
  constraint products_charged_price_nonneg   check (charged_price   is null or charged_price   >= 0),
  constraint products_corrected_price_nonneg check (corrected_price is null or corrected_price >= 0)
);

insert into public.products
  (id, category, real_price, charged_price, corrected_price, active, livraison,
   velizy_availability, thiais_availability, evry_availability, ikea_url, updated_at)
select
   id, category, real_price, charged_price, null, active, livraison,
   velizy_availability, thiais_availability, evry_availability, ikea_url, updated_at
from products_backup;

-- RLS + public read + updated_at trigger, as in the original table.
alter table public.products enable row level security;
drop policy if exists products_read on public.products;
create policy products_read on public.products for select using (true);
grant select on public.products to anon, authenticated;
drop trigger if exists products_touch on public.products;
create trigger products_touch before update on public.products
  for each row execute function public.touch_updated_at();
