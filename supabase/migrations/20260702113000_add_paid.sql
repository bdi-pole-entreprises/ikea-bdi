-- Payment status: the BDI marks it by hand (Table Editor) when the transfer arrives.
alter table public.orders add column if not exists paid boolean not null default false;

-- Lock: the web client can NEVER write the paid column (neither on insert nor on
-- update), even if it tampers with the requests. Table-level grants are replaced by
-- per-column grants; the RLS policies still apply on top.
revoke insert, update on table public.orders from anon, authenticated;
grant insert (user_id, email, name, items, profile) on public.orders to authenticated;
grant update (email, name, items, profile) on public.orders to authenticated;
