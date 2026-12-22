-- 08 07 2026: two aggregation views to prepare the purchase, for Oscar only (dashboard).
-- The problem they solve: orders live one per row in orders.items (jsonb v3) and there was no
-- PERMANENT way to see how many units of each product have to be bought nor the global total:
-- queries 1 and 3 of supabase/queries.sql do this same job, but they have to be pasted by hand into the
-- SQL Editor every time. VIEWS are used rather than a table because a view is computed when read:
-- it is always current, with no triggers and no synchronisation that could break. They appear in the Table
-- Editor next to the tables and are exported to CSV from the SQL Editor like any query.
--
--   * purchase_breakdown: one row per ordered product, with total units, units from
--     confirmed orders only (order_confirmed), people, charged subtotal, IKEA cost, current
--     charged price and the per-store availability from products (Velizy, Thiais, Evry) plus the
--     IKEA url. For the real purchase units_confirmed is what counts; units also includes unconfirmed
--     baskets.
--   * purchase_totals: a single row with people (total and confirmed), units, subtotal,
--     livraison, total charged to people, total to pay at the IKEA till (total_ikea) and the margin.
--
-- SECURITY (the REVOKEs are not optional): a view runs with the privileges of its
-- owner (postgres) and bypasses the RLS of orders. Without the revoke, the site's anon key could
-- read the aggregate of every order. With the revoke, only the dashboard/service_role sees them.
--
-- Rows of orders with the old items format ({id: units}, with no articles array): they
-- contribute no rows to purchase_breakdown and purchase_totals excludes them with the items ? 'articles' guard
-- (as queries.sql does). They migrate by themselves when their owner saves again.

create view public.purchase_breakdown as
select
  a->>'id'                                                    as product_id,
  sum((a->>'quantity')::int)                                  as units,
  sum((a->>'quantity')::int) filter (where o.order_confirmed) as units_confirmed,
  count(distinct o.user_id)                                   as people,
  sum((a->>'subtotal')::numeric)                              as subtotal_eur,
  sum((a->>'quantity')::int * (a->>'price_ikea')::numeric)    as cost_ikea_eur,
  p.charged_price,
  p.velizy_availability,
  p.thiais_availability,
  p.evry_availability,
  p.ikea_url
from public.orders o
cross join lateral jsonb_array_elements(o.items->'articles') a
left join public.products p on p.id = a->>'id'
group by a->>'id', p.charged_price, p.velizy_availability,
         p.thiais_availability, p.evry_availability, p.ikea_url
order by units desc;

revoke select on public.purchase_breakdown from anon, authenticated;

create view public.purchase_totals as
select
  count(*)                                    as people,
  count(*) filter (where order_confirmed)     as people_confirmed,
  sum((items->>'total_units')::int)           as units,
  sum((items->>'subtotal_charged')::numeric)  as subtotal_eur,
  sum((items->>'delivery_fee')::numeric)      as delivery_fees_eur,
  sum((items->>'total_charged')::numeric)     as total_charged_eur,
  sum((items->>'total_ikea')::numeric)        as total_ikea_eur,
  sum((items->>'total_charged')::numeric)
    - sum((items->>'total_ikea')::numeric)    as margin_eur
from public.orders
where items ? 'articles';

revoke select on public.purchase_totals from anon, authenticated;
