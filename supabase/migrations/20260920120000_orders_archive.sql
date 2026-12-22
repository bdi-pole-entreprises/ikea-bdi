-- The archive of the closed cycles (20 09 2026).
--
-- WHY A SECOND TABLE AND NOT A `cycle` COLUMN ON `orders`. Everything that counts reads `orders`
-- and nothing else: the admin page (`sb.from('orders')`), the three purchase views and the offline
-- report. So a cycle is taken out of every figure by MOVING its rows out of `orders`, with no
-- change to the site, to a policy or to a view. A `cycle` column would have needed a filter in
-- each of those readers, and `orders` is keyed by `user_id` alone, so a student who orders in two
-- cycles could not hold two rows.
--
-- SAME COLUMNS AS `orders`, plus the cycle label and the date of the move. `like` copies the
-- columns and their defaults; the three generated columns (phone, room, arrival_date) arrive as
-- plain columns, which is what lets `insert ... select o.*` write into them. NO FOREIGN KEY to
-- auth.users on purpose: the accounts of a closed cycle are deleted by reset_cycle.sql, and the
-- archived order must outlive them.
--
-- THE TWO OWN COLUMNS COME FIRST, and that is what keeps the move working after the schema grows.
-- reset_cycle.sql moves the rows with `select closing_cycle, now(), o.*`, which matches by
-- POSITION. A column added later lands at the END of both tables, so the lists still line up.
-- With the own columns last, the first new column of `orders` would have fallen on `cycle`.
--
-- THE RULE THIS TABLE ADDS: a migration that adds a column to `orders` adds the same column to
-- `orders_archive`, in the same migration.
--
-- `drop table if exists` because a first version of this file, with the own columns last, was
-- pushed and reverted within the hour on the same day, with the table still empty.
drop table if exists public.orders_archive;
create table public.orders_archive (
  cycle       text        not null,              -- '2026-27'
  archived_at timestamptz not null default now(),
  like public.orders including defaults,
  primary key (cycle, user_id)
);

-- RLS ON AND NOT A SINGLE POLICY, like `admins`: nobody reads or writes it through the API. It is
-- read from the dashboard. The revoke is belt and braces against the default grants Supabase gives
-- anon and authenticated on every new table of `public`.
alter table public.orders_archive enable row level security;
revoke all on public.orders_archive from anon, authenticated;
