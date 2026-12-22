-- 05 07 2026: two extra cleaning products requested by Óscar.
--   * PEPPRIG kit de nettoyage bleu/jaune (art. 80567621), 19,99 EUR.
--   * VINDSIKT pelle/balai bambou gris vert (art. 40608063), 15,99 EUR.
-- Both in the 'bathroom' category (there is no 'cleaning' category; the other PEPPRIG items already live there).
-- IDs follow the <english-descriptor>-<swedish-name> pattern, matching index.html (embedded PRODUCTS).
-- Availability = snapshot of the IKEA availability API of [[05 07 2026]] (cash&carry unit count
-- per store: Velizy 285, Thiais 432, Evry-Villabe 082).
--   PEPPRIG   : Velizy 21, Thiais 37, Evry 14. Livraison OK.
--   VINDSIKT  : Velizy 5,  Thiais 64, Evry 20. Livraison = false: the IKEA product page says
--               "Actuellement indisponible pour la livraison petit colis" (even though the API reports it
--               as within delivery range); the real state seen on the site is what is recorded.
-- Idempotent: on conflict (id) rewrites the values.

insert into public.products
  (id, category, real_price, charged_price, livraison, velizy_availability, thiais_availability, evry_availability, active, ikea_url)
values
  ('cleaning-kit-pepprig', 'bathroom', 19.99, null, true, '21', '37', '14', true, 'https://www.ikea.com/fr/fr/p/pepprig-kit-de-nettoyage-bleu-jaune-80567621/'),
  ('dustpan-broom-vindsikt', 'bathroom', 15.99, null, false, '5', '64', '20', true, 'https://www.ikea.com/fr/fr/p/vindsikt-pelle-balai-bambou-gris-vert-40608063/')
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
