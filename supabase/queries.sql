-- Order exploitation queries. Run them in the Supabase dashboard SQL Editor
-- (it runs as admin, so it sees every order; from the site the RLS prevents it).
-- SINCE 08 07 2026 queries 1 and 3 also exist as PERMANENT VIEWS in the database
-- (purchase_breakdown and purchase_totals, migration 20260708130000_purchase_summary_views.sql):
-- read them in the Table Editor with nothing to paste, always current, with confirmed units
-- (order_confirmed) and the per-store availability from products. These queries stay here
-- as reference and for one-off variants.
-- They only read rows with items->'articles' (format v2/v3); old-format orders migrate
-- on their own when their owner saves again. Since v3 (04 07 2026) each article does NOT store
-- names or size: the 'id' identifies the product (e.g. frying-pan-middagsmat) and 'url' is the last field.

-- 1) SHOPPING LIST: total units per product, with total cost and total charged.
--    The result is downloaded as CSV from the editor itself.
select
  a->>'id'                                                        as id,
  a->>'url'                                                       as url,
  sum((a->>'quantity')::int)                                      as total_quantity,
  count(distinct o.user_id)                                       as n_people,
  (a->>'price_ikea')::numeric                                     as price_ikea,
  sum((a->>'quantity')::int * (a->>'price_ikea')::numeric)        as total_cost_ikea,
  sum((a->>'quantity')::int * (a->>'price_charged')::numeric)     as total_charged
from orders o
cross join jsonb_array_elements(o.items->'articles') a
group by 1,2,5
order by total_quantity desc;

-- 2) THE SAME AGGREGATE AS A SINGLE JSON (to copy and process with Python).
select jsonb_pretty(jsonb_build_object(
  'generated_from', 'orders v2',
  'n_orders', (select count(*) from orders where items ? 'articles'),
  'articles', (
    select jsonb_agg(t order by t.total_quantity desc)
    from (
      select
        a->>'id'                                                    as id,
        a->>'url'                                                    as url,
        sum((a->>'quantity')::int)                                   as total_quantity,
        (a->>'price_ikea')::numeric                                  as price_ikea,
        sum((a->>'quantity')::int * (a->>'price_ikea')::numeric)     as total_cost_ikea,
        sum((a->>'quantity')::int * (a->>'price_charged')::numeric)  as total_charged
      from orders o
      cross join jsonb_array_elements(o.items->'articles') a
      group by 1,2,4
    ) t
  ),
  'total_cost_ikea', (
    select sum((a->>'quantity')::int * (a->>'price_ikea')::numeric)
    from orders o cross join jsonb_array_elements(o.items->'articles') a
  ),
  'total_charged', (
    select sum((a->>'quantity')::int * (a->>'price_charged')::numeric)
    from orders o cross join jsonb_array_elements(o.items->'articles') a
  )
));

-- 3) GLOBAL TOTALS AND MARGIN (charged minus real cost).
--    Since 03 07 2026 total_charged INCLUDES the delivery fee (10%);
--    subtotal_charged and delivery_fee break it down (old orders: null).
select
  count(*)                                          as n_orders,
  sum((items->>'total_units')::int)                 as total_units,
  sum((items->>'subtotal_charged')::numeric)        as subtotal_charged,
  sum((items->>'delivery_fee')::numeric)            as total_delivery_fee,
  sum((items->>'total_charged')::numeric)           as total_charged,
  sum((items->>'total_ikea')::numeric)              as total_cost_ikea,
  sum((items->>'total_charged')::numeric)
    - sum((items->>'total_ikea')::numeric)          as margin
from orders
where items ? 'articles';

-- 4) ORDERS PER PERSON, itemised (one line per article and person).
select
  o.email,
  a->>'id'                       as product,
  (a->>'quantity')::int          as units,
  (a->>'price_charged')::numeric as price_charged,
  (a->>'subtotal')::numeric      as subtotal,
  o.updated_at
from orders o
cross join jsonb_array_elements(o.items->'articles') a
order by o.email, product;

-- ============================================================================
-- PRICE CATALOGUE (products table). The site reads it on load and overrides
-- the code prices with it. It is usually edited in the Table Editor,
-- but here are SQL examples.
-- ============================================================================

-- 5) VIEW the catalogue with the effective charged price. Priority: corrected_price (manual
--    correction if IKEA changed the price) > charged_price (exact override) > real rounded to 0.5
--    with a minimum of 1 EUR (the same rule as the site).
select
  id, category, real_price,
  charged_price                                                                  as charged_override,
  corrected_price,
  coalesce(corrected_price, charged_price, greatest(1, round(real_price*2)/2))    as charged_effective,
  velizy_availability, thiais_availability, evry_availability, livraison, active
from public.products
order by category, id;

-- 6) CHANGE a product's real price (the site recomputes the charged one).
--    update public.products set real_price = 3.49 where id = 'pot-annons';

-- 7) SET an exact charged price (ignores the automatic rounding).
--    update public.products set charged_price = 5 where id = 'knives-snitta';
--    To go back to the automatic computation: set charged_price = null.

-- 7b) CORRECT the price if IKEA changed it: the site shows the new one in red, the old one struck
--     through and the notice "Ce prix a ete mis a jour".
--     update public.products set corrected_price = 4.5 where id = 'mug-fargklar';
--     To remove the correction (back to the normal price): set corrected_price = null.

-- 8) HIDE or show a product without deleting it.
--    update public.products set active = false where id = 'office-knife-stjarnstor';

-- 9) PAYMENT TRACKING: who has CONFIRMED their order (order_confirmed, the person ticks it on the
--    site; their order locks and the amount freezes) versus who is CONFIRMED by the BDI (paid).
--    Those who confirmed but are not yet 'paid' are the exact payments to look for in the bank:
--    total_charged is the amount they must have transferred, with the reference "IKEA 202627 Name".
select
  o.email,
  o.name,
  (o.profile->>'room')                                            as room,
  o.order_confirmed,
  o.paid,
  (o.items->>'total_charged')::numeric                            as total_charged,
  o.updated_at
from orders o
where jsonb_typeof(o.items->'articles') = 'array'
order by o.order_confirmed desc, o.paid, o.updated_at desc;

-- 9b) CONFIRM a received payment (turns on the green window on that person's site).
--     update public.orders set paid = true where email = 'prenom.nom@student-cs.fr';

-- 9c) UNLOCK an already-confirmed order (edge case: not paid yet and asks to change something).
--     Set order_confirmed to false and tell them to RELOAD the page: their order is editable again.
--     When they finish they will have to confirm again (the amount re-freezes with the new total).
--     update public.orders set order_confirmed = false where email = 'prenom.nom@student-cs.fr';

-- 10) CHANGE the delivery rate and the per-person maximum (the site reads them on load).
--     update public.settings set delivery_fee_rate = 0.05, max_per_person = 300;

-- 11) EDIT "how it works" and the FAQ (the site reads them on load; {MAX} and {RATE} it substitutes).
--     update public.faqs set answer_fr = '...', answer_en = '...' where position = 3;
--     update public.how_steps set body_fr = '...' where position = 1;
--     Hide a FAQ:  update public.faqs set active = false where position = 7;
--     Add a FAQ:   insert into public.faqs (position, question_fr, question_en, answer_fr, answer_en) values (14, '...', '...', '...', '...');

-- ============================================================================
-- PRICE-DELTA RECONCILIATION (if IKEA changed a price AFTER people had already
-- ordered and corrected_price was filled in).
-- ============================================================================

-- 12) RETROACTIVE DELTA per person. Compares what each person has FROZEN in their order
--     (price_charged per article, the amount they were charged) with the effective price TODAY in
--     products. Positive = they owe us more; negative = we owe them a refund. Reconciled ONLY on the
--     product subtotal, WITHOUT the 5% delivery fee (decided 08 07 2026, confirmed 09 07 2026).
--     Works even if the person does NOT reopen the site: it reads the frozen JSON and products, both
--     in the DB. A confirmed/paid order never re-saves its frozen price (autosave is cut off by
--     isLocked), so this query is the reconciliation path. The delta is settled by hand (at pickup)
--     and whoever already paid must be told: the query informs the BDI, not the person.
with effective as (
  select id,
         coalesce(corrected_price, charged_price, greatest(1, round(real_price*2)/2)) as charged_now
  from public.products
)
select
  o.email, o.name, o.order_confirmed, o.paid,
  round(sum(
    (coalesce(e.charged_now, (a->>'price_charged')::numeric) - (a->>'price_charged')::numeric)
    * (a->>'quantity')::int
  ), 2)                                                            as delta
from orders o
cross join jsonb_array_elements(o.items->'articles') a
left join effective e on e.id = a->>'id'
where jsonb_typeof(o.items->'articles') = 'array'
group by 1,2,3,4
having sum(
    (coalesce(e.charged_now, (a->>'price_charged')::numeric) - (a->>'price_charged')::numeric)
    * (a->>'quantity')::int
  ) <> 0
order by delta desc;

-- 12b) THE SAME DELTA, itemised per article (to see which product caused the difference and tell
--      the person). Only shows lines whose price changed. If a product was DELETED from products
--      (not just corrected), charged_now comes back null and the line still shows so you review it by hand.
with effective as (
  select id,
         coalesce(corrected_price, charged_price, greatest(1, round(real_price*2)/2)) as charged_now
  from public.products
)
select
  o.email,
  a->>'id'                                                         as product,
  (a->>'quantity')::int                                            as units,
  (a->>'price_charged')::numeric                                   as charged_unit,
  e.charged_now                                                    as current_unit,
  round((e.charged_now - (a->>'price_charged')::numeric) * (a->>'quantity')::int, 2) as delta_line
from orders o
cross join jsonb_array_elements(o.items->'articles') a
left join effective e on e.id = a->>'id'
where jsonb_typeof(o.items->'articles') = 'array'
  and e.charged_now is distinct from (a->>'price_charged')::numeric
order by o.email, product;
