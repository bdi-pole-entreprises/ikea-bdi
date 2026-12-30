-- 30 12 2026: the SOLHETTA E14 bulb, 705.839.66, pack of 2, for the SVALLET lamp. TERTIAL takes the E27 one.
-- The stock is only a photo of that day: read it live before buying.
insert into public.products
  (id, category, real_price, charged_price, livraison,
   velizy_availability, thiais_availability, evry_availability, active, ikea_url)
values
  ('led-bulb-solhetta-e14', 'lighting', 4.99, 5, true,
   '15', '1088', '892', true, 'https://www.ikea.com/fr/fr/p/solhetta-ampoule-a-led-e14-470-lumen-globe-opalin-70583966/')
on conflict (id) do update set
  category = excluded.category, real_price = excluded.real_price,
  charged_price = excluded.charged_price, livraison = excluded.livraison,
  velizy_availability = excluded.velizy_availability, thiais_availability = excluded.thiais_availability,
  evry_availability = excluded.evry_availability, active = excluded.active, ikea_url = excluded.ikea_url;
