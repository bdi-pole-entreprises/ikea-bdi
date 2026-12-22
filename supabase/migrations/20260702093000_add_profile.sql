-- Personal details of the person (name, phone, room...), in JSON like the order.
-- They fill them in the first time they identify and can change them afterwards.
alter table public.orders add column if not exists profile jsonb;
