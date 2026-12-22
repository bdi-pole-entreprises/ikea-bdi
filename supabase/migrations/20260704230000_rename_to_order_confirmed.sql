-- The user checkbox changes meaning: it is no longer "I have paid" but "I confirm my order
-- (final)". On ticking it, the site LOCKS the editing of THAT user, as if the deadline had
-- passed, and shows them the virement details for the now frozen amount. The user thereby declares
-- that they will not modify the order and that they commit to coming to collect it. We rename the
-- column so the name does not mislead: transfer_declared -> order_confirmed.
alter table public.orders rename column transfer_declared to order_confirmed;

-- The per-column grants survive the rename; they are re-granted for clarity.
-- (It is still writable by the user, unlike 'paid', which only the BDI sets.)
grant insert (order_confirmed) on public.orders to authenticated;
grant update (order_confirmed) on public.orders to authenticated;
