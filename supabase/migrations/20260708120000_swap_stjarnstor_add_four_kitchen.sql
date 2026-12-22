-- 08 07 2026: four kitchen products requested by Óscar.
--   * FÖRDUBBLA lot de 2 couteaux gris (art. 00436790), 3,99 EUR -> REPLACES the office knife
--     STJÄRNSTÖR (id office-knife-stjarnstor), which is removed from the table.
--   * MOPSIG ménagère 16 pièces (art. 00343003), 4,99 EUR (new entry).
--   * FINFÖRDELA planche à découper flexible, lot de 2 (art. 50613016), 1,99 EUR (new entry).
--   * GUBBRÖRA spatule en silicone vert/blanc (art. 70527348), 1,49 EUR (new entry).
-- All in the 'kitchen' category. IDs follow the <english-descriptor>-<swedish-name> pattern, matching
-- index.html (embedded PRODUCTS).
-- charged_price populated like the other rows: greatest(1, round(real_price*2)/2)
--   (4.99->5, 1.99->2, 3.99->4, 1.49->1.5).
-- Availability = snapshot of the IKEA availability API of [[08 07 2026]] (cash&carry
-- unit count per store: Velizy 285, Thiais 432, Evry-Villabe 082). ASCII-only values.
--   MOPSIG      : Velizy 456, Thiais 754, Evry 410.  Livraison OK.
--   FINFORDELA  : Velizy 732, Thiais 364, Evry 1234. Livraison OK.
--   FORDUBBLA   : Velizy 'Not sold' (cash&carry unavailable / no units), Thiais 79,
--                 Evry 209. Livraison OK.
--   GUBBRORA    : Velizy 248, Thiais 159, Evry 181.  Livraison OK.
-- Net: -1 (STJÄRNSTÖR) +4 = 51 products in total (48 before).
-- Idempotent: it deletes STJÄRNSTÖR if it exists and on conflict (id) rewrites the values.

delete from public.products where id = 'office-knife-stjarnstor';

insert into public.products
  (id, category, real_price, charged_price, livraison, velizy_availability, thiais_availability, evry_availability, active, ikea_url)
values
  ('knives-fordubbla', 'kitchen', 3.99, 4, true, 'Not sold', '79', '209', true, 'https://www.ikea.com/fr/fr/p/foerdubbla-lot-de-2-couteaux-gris-00436790/'),
  ('cutlery-set-mopsig', 'kitchen', 4.99, 5, true, '456', '754', '410', true, 'https://www.ikea.com/fr/fr/p/mopsig-menagere-16-pieces-00343003/'),
  ('chopping-board-finfordela', 'kitchen', 1.99, 2, true, '732', '364', '1234', true, 'https://www.ikea.com/fr/fr/p/finfoerdela-planche-a-decouper-flexible-vert-fonce-gris-turquoise-50613016/'),
  ('spatula-gubbrora', 'kitchen', 1.49, 1.5, true, '248', '159', '181', true, 'https://www.ikea.com/fr/fr/p/gubbroera-spatule-en-silicone-vert-blanc-70527348/')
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
