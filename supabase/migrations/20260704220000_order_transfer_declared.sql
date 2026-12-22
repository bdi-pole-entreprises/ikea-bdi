-- The "j'ai fait le virement" checkbox that the USER themselves ticks on the site once the
-- transfer is done. Unlike 'paid' (which only the BDI sets and the client cannot write),
-- 'transfer_declared' IS writable by the user, and is saved in real time. That way the BDI sees
-- in the Table Editor who declares having paid and cross-checks it against the bank account before
-- setting paid=true (which is what turns on the green confirmation window on the site).
alter table public.orders add column if not exists transfer_declared boolean not null default false;

-- The new column is added to the client per-column grants (the lock on 'paid' is unchanged).
grant insert (transfer_declared) on public.orders to authenticated;
grant update (transfer_declared) on public.orders to authenticated;
