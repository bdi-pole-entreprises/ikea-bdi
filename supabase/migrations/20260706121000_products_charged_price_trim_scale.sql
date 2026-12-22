-- 06 07 2026: cleans the scale of charged_price in the live database.
-- The previous migration (20260706120000) was already applied to the remote when charged_price was filled
-- with round(real_price*2)/2, and that numeric division dragged in scale zeros (7.0000000000000000
-- instead of 7). trim_scale() removes them: integers stay integers (7, 8, 20) and only the
-- half-euro products keep one decimal (6.5, 1.5, 2.5, 3.5, 4.5). It changes no amount,
-- only the representation. The values shown on the site are identical.

update public.products
   set charged_price = trim_scale(charged_price)
 where charged_price is not null;
