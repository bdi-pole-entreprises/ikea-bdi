-- Reorders the boolean columns of public.orders so that 'order_confirmed' comes BEFORE
-- 'paid' in the Table Editor (Óscar asked for it, for reading comfort). Postgres does not allow
-- reordering columns in place, so ONLY the 'paid' column is RECREATED (NOT the whole table):
-- on being recreated it lands at the end, right after 'order_confirmed', keeping its data.
--
-- It is safe because:
--   - 'paid' is NOT in any per-column grant (it is BDI-only: the client never writes it),
--     so recreating it alters neither the lock nor the grants of the other columns.
--   - No RLS policy references 'paid'.
--   - The orders_touch trigger only touches updated_at; it is disabled during the copy so as not
--     to refresh the updated_at of every row.
-- After recreating it, 'paid' again has NO grant for the client (it stays BDI-only).

alter table public.orders disable trigger orders_touch;

alter table public.orders add column paid_new boolean not null default false;
update public.orders set paid_new = paid;
alter table public.orders drop column paid;
alter table public.orders rename column paid_new to paid;

alter table public.orders enable trigger orders_touch;
