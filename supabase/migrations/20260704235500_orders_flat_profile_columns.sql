-- Read-only "flat" columns so the personal details can be read in the Table Editor without opening
-- the 'profile' JSON. 'profile' is KEPT as it is (the frontend still writes and reads it the same way,
-- nothing changes on the site). These columns are GENERATED ... STORED: Postgres computes them by
-- itself from 'profile' on every insert/update and fills them in for the rows that already exist when
-- they are created, so they are always in sync with 'profile'.
--
-- They are READ ONLY (a generated column cannot be written by hand). To change someone's details
-- you edit 'profile' (or the person saves again from the site); the flat ones update by
-- themselves. That is why they need no grants: the client write lock does not affect them.
--
-- 'name' is NOT touched: it already exists as a normal column and the frontend keeps it current (first + last).
-- They are stored as text; 'arrival_date' stays as text ("2026-07-16") on purpose, because a
-- generated column requires an immutable expression and the text->date cast is not one.

alter table public.orders
  add column if not exists phone        text generated always as (profile->>'phone') stored,
  add column if not exists room         text generated always as (profile->>'room') stored,
  add column if not exists arrival_date text generated always as (profile->>'arrival_date') stored;
