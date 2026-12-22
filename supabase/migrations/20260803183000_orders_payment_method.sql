-- 03 08 2026: payment_method column of orders, BDI only.
--
-- WHY IT EXISTS: Oscar asked for how each person pays to be a REAL column instead of something
-- the orders report had to guess. Until today reports/build_orders_report.py inferred the
-- payment channel from the wording of "Observations", which only held as long as nobody
-- rephrased that free text. Now the fact is stored where it can be read, filtered and trusted.
--
-- "Observations" IS LEFT EXACTLY AS IT IS and the two do not overlap: this column says HOW the
-- money comes, the text says whatever a row needs explaining (who paid for whom, a transfer not
-- visible in the bank yet, a refund owed). Do not move the text into this column and do not stop
-- writing observations because of it.
--
-- VALUES: 'cash' (pays in cash on arrival) and 'transfer' (bank transfer, whoever sends it, since
-- a transfer from a relative or from someone of the BDI as intermediary is still a transfer). NULL
-- means not decided yet, which is what an unpaid row carries. The CHECK keeps a typo out; add a
-- value to it if a third way of paying ever appears.
--
-- GRANTS: none is given, the same choice as with paid and "Observations". INSERT and UPDATE on
-- orders are granted column by column to authenticated, so a new column is not writable from the
-- frontend unless it is added to that list. Reading is table-level, so a student can read their
-- own payment_method through the API; 'cash' or 'transfer' is nothing to hide.

alter table public.orders add column if not exists payment_method text
  constraint orders_payment_method_check check (payment_method in ('cash', 'transfer'));

-- Backfill from what the database already knows, so the column starts complete: the cash payers
-- are the rows carrying the standardised cash wording in "Observations", every other paid row is
-- a transfer, and unpaid rows stay null. Written to be re-runnable (it only fills nulls).
update public.orders
   set payment_method = case
         when "Observations" ilike '%cash on arrival%' then 'cash'
         else 'transfer'
       end
 where paid and payment_method is null;
