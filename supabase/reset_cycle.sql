-- RESET THE OPERATION FOR A NEW CYCLE. Run once per cycle (two a year), in the Supabase SQL editor, as a whole.
-- The procedure around it is the vault note "How to reset the IKEA x BDI operation for a new cycle".
--
-- EDIT THE FOUR VALUES BELOW, then run the whole file. It is ONE statement, so it is all or
-- nothing: if any step fails, nothing is changed.
--
-- WHAT IT DOES, in order:
--   1. refuses to run if that cycle is already archived AND `orders` still holds rows, which is
--      a wrong label: those rows belong to another cycle. With `orders` empty it goes on, so a
--      cycle whose orders were archived ahead of the reset (2026-27 was, on 20 09 2026) and a
--      second run by mistake both pass, and both archive 0 rows
--   2. moves every row of `orders` into `orders_archive`, labelled with the closing cycle, and
--      checks that as many rows arrived as there were
--   3. empties `orders`, so the admin page, the purchase views and the report start from zero
--   4. deletes last cycle's accounts, EXCEPT the people listed in `admins`
--   5. sets the new closing date, cap and delivery fee in `settings`
--   6. clears the manual price corrections of the closed cycle
--
-- DRY RUN: to see what it would do without changing anything, add this line just before the
-- final `end $$;` and run it. The error it raises IS the result, and it undoes every step:
--   raise exception 'DRY RUN: % archived, % left in orders', n_archived, (select count(*) from public.orders);
do $$
declare
  closing_cycle text        := '2026-27';                    -- EDIT: the cycle being closed
  new_deadline  timestamptz := '2027-08-01T20:00:00+02:00';  -- EDIT: closing date of the new cycle, Paris time
  new_cap       numeric     := 300;                          -- EDIT: euros per person, delivery fee included
  new_fee       numeric     := 0.05;                         -- EDIT: delivery fee, a fraction (0.05 = 5 %)
  n_orders   int;
  n_archived int;
begin
  if exists (select 1 from public.orders_archive where cycle = closing_cycle)
     and exists (select 1 from public.orders) then
    raise exception 'cycle % is already archived and orders is not empty: wrong label? nothing was changed', closing_cycle;
  end if;

  select count(*) into n_orders from public.orders;
  insert into public.orders_archive select closing_cycle, now(), o.* from public.orders o;
  get diagnostics n_archived = row_count;
  if n_archived <> n_orders then
    raise exception 'archived % rows but orders holds %, nothing was changed', n_archived, n_orders;
  end if;

  delete from public.orders;
  delete from auth.users u
   where lower(u.email) not in (select lower(a.email) from public.admins a);

  update public.settings
     set deadline = new_deadline, max_per_person = new_cap, delivery_fee_rate = new_fee;
  update public.products set corrected_price = null where corrected_price is not null;

  raise notice 'cycle % closed: % orders archived', closing_cycle, n_archived;
end $$;

-- The check to read afterwards: one line per archived cycle.
select cycle, count(*) as orders, min(archived_at) as archived_at
  from public.orders_archive group by cycle order by cycle;
