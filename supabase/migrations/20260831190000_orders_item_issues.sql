-- 31 08 2026: issue_ids, the third thing the admin page marks, and the first one per LINE.
--
-- WHY IT EXISTS: on pickup day some products come up short: IKEA did not deliver them, stock ran
-- out, or a unit is missing from the bundle. The two existing marks are per PERSON (the bundle was
-- handed over, the cash is in the safe) and neither can say WHICH line of a bundle failed. This one
-- is per person AND per product, so the team can mark a problem line during the pickups and later
-- know what to reorder.
--
-- WHAT IT IS: the ids of the products of THAT person's order whose line has a problem. A tick and
-- nothing else, no reason and no quantity; the reason belongs in "Observations", which is where the
-- free text of this table has always lived. It marks the whole line, whatever the quantity ordered.
--
-- WHY AN ARRAY OF IDS AND NOT A TABLE: the order is already one jsonb row, so a marked line is one
-- id inside that same row, read and written with it. A stale id costs nothing, and this project has
-- already shrunk a paid basket twice: the page counts a marked line only while the id is still in
-- items->'articles', so the array self heals and is never authoritative about what was ordered.
--
-- THIS COLUMN IS NOT THE IKEA CLAIM. The recount note (Recuento empirico de la entrega IKEA del BDI
-- 2026-27) sizes what IKEA owes US, per reference; issue_ids sizes what WE failed to hand a
-- student, per person. Different questions, sums that need not match, neither derived from the
-- other, exactly as cash_in_safe_at is never derived from paid.
--
-- SAME SHAPE AS collected_at AND cash_in_safe_at, on purpose. NO GRANTS AT ALL: insert and update
-- on orders are granted column by column to authenticated (20260702113000_add_paid.sql), so a new
-- column is ungranted by construction and nothing reaches it from the frontend. The only way in is
-- the security definer function below, which re-checks is_admin() itself. READ is table level like
-- every other column, so a student can read their own issue_ids through the API exactly as they can
-- read their own paid and payment_method; nothing on the students' site shows it, and index.html
-- selects an explicit column list that does not include it. Read the security notes of migration
-- 20260804120000 before touching this one.
--
-- THE orders_touch TRAP DOES NOT APPLY HERE: adding a column with a constant default neither fires
-- a row trigger nor rewrites the rows, so no row's updated_at moves. The single-row update inside
-- the function below DOES fire it, which is what that trigger is for.

alter table public.orders
  add column if not exists issue_ids jsonb not null default '[]'::jsonb;

comment on column public.orders.issue_ids is
  'Product ids of this order whose line has a problem (not delivered, out of stock, to reorder). '
  'Written only through public.set_item_issue(). No grants: BDI only.';

-- The write. Idempotent in both directions: `jsonb - text` deletes every matching string element of
-- an array, so ticking twice cannot duplicate an id and unticking an absent one is a no-op. It
-- returns the resulting array and the page stores THAT, never a value it made up locally, which is
-- the contract set_collected() and set_cash_in_safe() already have.
--
-- IT DOES NOT CHECK THAT THE PRODUCT IS IN THE ORDER, deliberately: an id that is not, or no longer
-- is, in items->'articles' is simply never counted by the page, so validating here would mean
-- parsing the order jsonb to reject something harmless.

create or replace function public.set_item_issue(p_email text, p_product_id text, p_flag boolean)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v jsonb;
begin
  if not public.is_admin() then
    raise exception 'not authorised: only an admin can flag a product line';
  end if;

  update public.orders
     set issue_ids = case when p_flag
                          then (issue_ids - p_product_id) || jsonb_build_array(p_product_id)
                          else  issue_ids - p_product_id
                     end
   where lower(email) = lower(p_email)
  returning issue_ids into v;

  if not found then
    raise exception 'no order found for %', p_email;
  end if;

  return v;
end;
$$;

revoke all on function public.set_item_issue(text, text, boolean) from public;
grant execute on function public.set_item_issue(text, text, boolean) to authenticated;
