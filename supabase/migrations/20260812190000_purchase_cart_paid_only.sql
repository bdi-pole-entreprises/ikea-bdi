-- 12 08 2026: purchase_cart, the shopping list of PAID orders only. Oscar's rule of that day:
-- the IKEA cart is filtered by paid, ALWAYS.
--
-- The problem it solves: purchase_breakdown aggregates every order whatever its payment state, so the
-- cart built from it on 04 08 2026 carried 40 units of an order that was never paid (223,41 EUR
-- of IKEA cost). Nothing was wrong with the view; the filter simply did not exist, and
-- remembering to apply it by hand is exactly what failed. A column would have failed the same way,
-- since it can be read or ignored. A view whose NAME says what it is for cannot be misread:
-- purchase_breakdown answers "what did people order", purchase_cart answers "what do we buy".
--
-- SO THE CART IS FILLED AND VERIFIED FROM THIS VIEW, never from purchase_breakdown. The verification
-- of the cart compares against it too, per line and on the sum of cost_ikea_eur.
--
-- The eight cash payers ARE included: they carry paid = true by Oscar's decisions of 01 to 03 08 2026,
-- which is the accounting fact this filter reads. The filter is on paid, not on money seen in the bank.
--
-- SECURITY: the revoke is not optional and is the same as on the other two views. A view runs with the
-- privileges of its owner (postgres) and bypasses the RLS of orders, so without it the site's anon key
-- would read the aggregate of every order.

create view public.purchase_cart as
select
  a->>'id'                                                    as product_id,
  sum((a->>'quantity')::int)                                  as units,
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
where o.paid
group by a->>'id', p.charged_price, p.velizy_availability,
         p.thiais_availability, p.evry_availability, p.ikea_url
order by units desc;

revoke select on public.purchase_cart from anon, authenticated;
