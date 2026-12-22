-- 06 07 2026: new product JALL sechoir interieur/exterieur blanc (art. 80242892), 9,99 EUR.
-- Oscar moved it from "things I wouldn't buy this year" into the sales catalogue. Category 'living-room'
-- (next to the other drying rack, FROST). id follows the <english-descriptor>-<swedish> pattern, as in index.html.
-- Availability = IKEA availability API of [[06 07 2026]] (cash&carry units per store:
-- Velizy 285, Thiais 432, Evry-Villabe 082): Velizy 21, Thiais 39, Evry 123. Livraison OK
-- (homeDelivery range.inRange = true, HIGH_IN_STOCK). Incl. 0,22 EUR of eco-part.
-- charged_price is set explicitly to 10 (9,99 rounded to the nearest 0,5), consistent with the
-- policy of 06 07 2026 of storing the charged price in the column. Idempotent: on conflict rewrites.

insert into public.products
  (id, category, real_price, charged_price, livraison, velizy_availability, thiais_availability, evry_availability, active, ikea_url)
values
  ('drying-rack-jall', 'living-room', 9.99, 10, true, '21', '39', '123', true, 'https://www.ikea.com/fr/fr/p/jaell-sechoir-interieur-exterieur-blanc-80242892/')
on conflict (id) do update set
  category            = excluded.category,
  real_price          = excluded.real_price,
  charged_price       = excluded.charged_price,
  livraison           = excluded.livraison,
  velizy_availability = excluded.velizy_availability,
  thiais_availability = excluded.thiais_availability,
  evry_availability   = excluded.evry_availability,
  active              = excluded.active,
  ikea_url            = excluded.ikea_url;
