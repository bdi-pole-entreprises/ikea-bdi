-- 06 07 2026: fills charged_price for ALL the products that still had it null.
-- Until now charged_price was null on all 47 rows, so the site computed the
-- charged price in JS (chargedPrice = max(1, the real price rounded to the nearest 0,5)) and that
-- value was NOT recorded in the database: Oscar could neither see nor control the list
-- of charged prices without opening the site. This UPDATE materialises that same computation in the
-- charged_price column, so that:
--   * real_price      = the real IKEA price (cost reference).
--   * charged_price   = the price actually charged, now explicit and editable in the Table Editor.
-- The SQL formula GREATEST(1, ROUND(real_price*2)/2) is identical, value by value, to the
-- chargedPrice(v) function of the frontend (verified against the 47 prices: 0 discrepancies), so the
-- prices the user sees do NOT change; they only go from computed to stored. The site already reads
-- charged_price and uses it as an override (baseCharged), so from now on the charged price
-- COMES from this column, not from the default computation.
--
-- Only rows where charged_price IS NULL are touched, so no future manual edit is overwritten. To
-- change what is charged for a product, edit its charged_price here (real_price stays as the
-- cost reference). corrected_price remains reserved for when IKEA changes a price at the last minute.

-- trim_scale() removes the surplus scale zeros dragged in by the numeric/2 division
-- (otherwise 6.99 would give charged_price = 7.0000000000000000). That way integers stay integers
-- (7, 20) and only the half euros keep one decimal (6.5, 1.5, 4.5).
update public.products
   set charged_price = trim_scale(greatest(1, round(real_price * 2) / 2))
 where charged_price is null;
