-- Per-order cap and livraison rate, editable from settings next to deadline.
-- The site reads them on load: update settings set max_per_person = 250; (for example)
-- delivery_fee_rate is a fraction: 0.10 = 10 % on the sous-total of the order.
alter table public.settings
  add column if not exists max_per_person numeric not null default 200,
  add column if not exists delivery_fee_rate numeric not null default 0.10;
