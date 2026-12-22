-- Price catalogue editable from Supabase.
-- Goal: let Óscar change the prices and the data of every product at any time
-- from the Table Editor, without touching the code. The site reads this table on load and
-- OVERWRITES with it the real price, the charged price (if set) and the
-- 'active' flag of the products embedded in index.html. If the table cannot be read,
-- the site carries on with the prices in the code (safe degradation).
--
-- How to change a price: in the Table Editor, edit 'real_price' (the real IKEA price)
-- or 'charged_price' (the price we charge). If 'charged_price' is null, the site computes
-- the charged one by rounding the real price to the nearest 0,5 with a minimum of 1 € (today's rule).
-- To hide a product without deleting it: set 'active' = false.

create table if not exists public.products (
  id            text primary key,          -- matches the product id in index.html
  sw            text,                       -- IKEA Swedish name (human reference)
  category      text,
  name_fr       text,
  name_en       text,
  real_price    numeric not null,           -- real IKEA France price
  charged_price numeric,                     -- charged price; null => the site computes it
  ikea_url      text,
  at_velizy     boolean,                     -- available at the Vélizy store
  livraison     boolean,                     -- available for delivery (livraison)
  velizy_note   text,                        -- stock detail exactly as checked
  active        boolean not null default true,
  updated_at    timestamptz not null default now(),
  constraint products_real_price_nonneg check (real_price >= 0),
  constraint products_charged_price_nonneg check (charged_price is null or charged_price >= 0)
);

-- Public read (the site uses the anon key); writes only from the dashboard/service_role.
alter table public.products enable row level security;
drop policy if exists products_read on public.products;
create policy products_read on public.products for select using (true);
grant select on public.products to anon, authenticated;

-- Keep updated_at current (reuses the function created in the init).
drop trigger if exists products_touch on public.products;
create trigger products_touch before update on public.products
  for each row execute function public.touch_updated_at();

-- Initial seed with the September 2026 catalogue (44 products), generated from the
-- code and the catalogue note. Re-runnable: on conflict updates the data.
insert into public.products
  (id, sw, category, name_fr, name_en, real_price, charged_price, ikea_url, at_velizy, livraison, velizy_note, active)
values
  ('sabana-bajera', 'DVALA', 'dormitorio', 'Drap-housse', 'Fitted sheet', 7.99, null, 'https://www.ikea.com/fr/fr/p/dvala-drap-housse-blanc-00357226/', true, true, '✅ (308)', true),
  ('almohada', 'SANDGRÄSMAL', 'dormitorio', 'Oreiller', 'Pillow', 4.49, null, 'https://www.ikea.com/fr/fr/p/sandgraesmal-oreiller-00544884/', true, true, '✅ (50)', true),
  ('edredon-ligero', 'SANDGRÄSMAL', 'dormitorio', 'Couette légère', 'Light duvet', 6.99, null, 'https://www.ikea.com/fr/fr/p/sandgraesmal-couette-legere-00594869/', false, true, '❌ Not sold', true),
  ('funda-nordica', 'ÄNGSLILJA', 'dormitorio', 'Housse de couette', 'Duvet cover set', 19.99, null, 'https://www.ikea.com/fr/fr/p/aengslilja-housse-de-couette-et-1-taie-blanc-50608915/', true, true, '✅ (only 10)', true),
  ('lampara-tertial', 'TERTIAL', 'iluminacion', 'Lampe de bureau', 'Desk lamp', 9.99, null, 'https://www.ikea.com/fr/fr/p/tertial-lampe-de-bureau-gris-fonce-50355395/', true, true, '✅ (43)', true),
  ('lampara-svallet', 'SVALLET', 'iluminacion', 'Lampe de bureau', 'Desk lamp', 3.99, null, 'https://www.ikea.com/fr/fr/p/svallet-lampe-de-bureau-gris-fonce-blanc-70358487/', true, true, '✅ (154)', true),
  ('mesa-lack', 'LACK', 'salon', 'Table d''appoint', 'Side table', 6.99, null, 'https://www.ikea.com/fr/fr/p/lack-table-dappoint-blanc-30514791/', true, true, '✅ Velizy', true),
  ('regleta', 'KOPPLA', 'salon', 'Multiprise 6 prises', 'Power strip, 6 sockets', 11.99, null, 'https://www.ikea.com/fr/fr/p/koppla-bloc-multiprise-6pr-interrupteur-blanc-20412024/', false, true, '❌ Not sold', true),
  ('regleta-2', 'KOPPLA', 'salon', 'Multiprise 2 prises', 'Power strip, 2 sockets', 1.99, null, 'https://www.ikea.com/fr/fr/p/koppla-multiprise-2-prises-blanc-60412022/', true, true, '✅ (137)', true),
  ('tendedero', 'FROST', 'salon', 'Séchoir à linge', 'Drying rack', 24.99, null, 'https://www.ikea.com/fr/fr/p/frost-sechoir-interieur-exterieur-blanc-40244831/', true, true, '✅ (23)', true),
  ('cesto-slibb', 'SLIBB', 'salon', 'Panier à linge', 'Laundry basket', 5.99, null, 'https://www.ikea.com/fr/fr/p/slibb-panier-a-linge-blanc-70612723/', true, true, '✅ (65)', true),
  ('perchas', 'SPRUTTIG', 'salon', 'Cintres', 'Hangers', 3.5, null, 'https://www.ikea.com/fr/fr/p/spruttig-cintre-noir-20317079/', true, true, '✅ (733)', true),
  ('gancho-enudden', 'ENUDDEN', 'salon', 'Patère pour porte', 'Door hook', 3.99, null, 'https://www.ikea.com/fr/fr/p/enudden-patere-pour-porte-blanc-60251665/', true, true, '✅ (316)', true),
  ('cajas-skubb', 'SKUBB', 'salon', 'Rangement 6 pièces', 'Storage set', 4.99, null, 'https://www.ikea.com/fr/fr/p/skubb-rangement-6-pieces-blanc-00428549/', true, true, '✅ (100)', true),
  ('alfombra-bano', 'ALSTERN', 'bano', 'Tapis de bain', 'Bath mat', 6.99, null, 'https://www.ikea.com/fr/fr/p/alstern-tapis-de-bain-blanc-00447350/', true, true, '✅ (178)', true),
  ('toalla', 'VÅGSJÖN', 'bano', 'Drap de bain', 'Bath towel', 7.99, null, 'https://www.ikea.com/fr/fr/p/vagsjoen-drap-de-bain-gris-fonce-30609143/', true, true, '✅ (49)', true),
  ('toalla-pequena', 'VÅGSJÖN', 'bano', 'Serviette de toilette', 'Hand towel', 2.99, null, 'https://www.ikea.com/fr/fr/p/vagsjoen-serviette-de-toilette-gris-fonce-00609149/', true, true, '✅ (45)', true),
  ('papelera', 'FNISS', 'bano', 'Poubelle', 'Bin', 1.99, null, 'https://www.ikea.com/fr/fr/p/fniss-poubelle-blanc-40295439/', false, true, '❌ Not sold', true),
  ('escobilla', 'BOLMEN', 'bano', 'Brosse WC', 'Toilet brush', 1.49, null, 'https://www.ikea.com/fr/fr/p/bolmen-porte-brosse-wc-blanc-40574435/', true, true, '✅ (96)', true),
  ('ganchos-tisken', 'TISKEN', 'bano', 'Crochets à ventouse', 'Suction hooks', 3.99, null, 'https://www.ikea.com/fr/fr/p/tisken-crochet-avec-ventouse-blanc-70381275/', true, true, '✅ (336)', true),
  ('cesta-tisken', 'TISKEN', 'bano', 'Panier à ventouse', 'Suction basket', 4.99, null, 'https://www.ikea.com/fr/fr/p/tisken-panier-a-ventouse-blanc-40381253/', true, true, '✅ (107)', true),
  ('estanteria-vesken', 'VESKEN', 'bano', 'Étagère', 'Shelf unit', 9.99, null, 'https://www.ikea.com/fr/fr/p/vesken-etagere-blanc-40307866/', true, true, '✅ (154)', true),
  ('bayetas-pepprig', 'PEPPRIG', 'bano', 'Chiffons microfibres', 'Microfibre cloths', 1.49, null, 'https://www.ikea.com/fr/fr/p/pepprig-chiffon-microfibres-20575638/', true, true, '✅ (100)', true),
  ('recogedor-pepprig', 'PEPPRIG', 'bano', 'Pelle et balayette', 'Dustpan and brush', 1.99, null, 'https://www.ikea.com/fr/fr/p/pepprig-pelle-et-balayette-gris-10527087/', true, true, '✅ (364)', true),
  ('cuchillos-snitta', 'SNITTA', 'cocina', 'Couteaux', 'Knives', 4.99, null, 'https://www.ikea.com/fr/fr/p/snitta-couteau-noir-00287295/', true, true, '✅ Velizy', true),
  ('cuchillo-stjarnstor', 'STJÄRNSTÖR', 'cocina', 'Couteau d''office', 'Office knife', 2.99, null, 'https://www.ikea.com/fr/fr/p/stjaernstoer-couteau-doffice-acier-inoxydable-gris-fonce-30598489/', true, true, '✅ Velizy', true),
  ('tenedores-martorp', 'DRAGON', 'cocina', 'Fourchettes', 'Forks', 3.99, null, 'https://www.ikea.com/fr/fr/p/dragon-fourchette-acier-inoxydable-00515527/', true, true, '✅ Velizy', true),
  ('cucharas-fornuft', 'FÖRNUFT', 'cocina', 'Cuillères', 'Spoons', 2.49, null, 'https://www.ikea.com/fr/fr/p/foernuft-cuillere-acier-inoxydable-90428489/', true, true, '✅ (68)', true),
  ('escurrecubiertos-ordning', 'ORDNING', 'cocina', 'Égouttoir à couverts', 'Cutlery drainer', 2.99, null, 'https://www.ikea.com/fr/fr/p/ordning-egouttoir-a-couverts-acier-inoxydable-30011832/', true, true, '✅ (579)', true),
  ('plato-llano', 'OFTAST', 'cocina', 'Assiette plate', 'Plate', 0.59, null, 'https://www.ikea.com/fr/fr/p/oftast-assiette-blanc-30258913/', true, false, '✅ (1045)', true),
  ('plato-hondo', 'OFTAST', 'cocina', 'Assiette creuse', 'Soup plate', 0.59, null, 'https://www.ikea.com/fr/fr/p/oftast-assiette-creuse-blanc-00318942/', true, false, '✅ (1183)', true),
  ('bol-oftast', 'OFTAST', 'cocina', 'Bol', 'Bowl', 0.59, null, 'https://www.ikea.com/fr/fr/p/oftast-bol-blanc-80258915/', true, false, '✅ (1024)', true),
  ('taza-vardera', 'FÄRGKLAR', 'cocina', 'Tasse', 'Mug', 2.99, null, 'https://www.ikea.com/fr/fr/p/faergklar-tasse-mat-vert-40478189/', true, true, '✅ Velizy', true),
  ('tuppers-pruta', 'PRUTA', 'cocina', 'Boîtes de conservation', 'Food containers', 6.99, null, 'https://www.ikea.com/fr/fr/p/pruta-boite-de-conservation-17-pieces-vert-10597099/', true, true, '✅ (103)', true),
  ('sarten-annons', 'ANNONS', 'cocina', 'Faitout avec couvercle', 'Pot with lid', 6.99, null, 'https://www.ikea.com/fr/fr/p/annons-faitout-avec-couvercle-verre-acier-inoxydable-80298474/', true, true, '✅ (130)', true),
  ('sarten-middagsmat', 'MIDDAGSMAT', 'cocina', 'Poêle', 'Frying pan', 9.99, null, 'https://www.ikea.com/fr/fr/p/middagsmat-poele-revetement-anti-adherent-acier-inoxydable-00545218/', true, true, '✅ (47)', true),
  ('escurridor', 'UPPFYLLD', 'cocina', 'Passoire', 'Colander', 1.49, null, 'https://www.ikea.com/fr/fr/p/uppfylld-passoire-vert-vif-60521945/', true, true, '✅ (166)', true),
  ('hervidor-vattentat', 'VATTENTÄT', 'cocina', 'Bouilloire', 'Kettle', 19.99, null, 'https://www.ikea.com/fr/fr/p/vattentaet-bouilloire-acier-inoxydable-noir-20239595/', false, true, '❌ Not sold', true),
  ('cuchara-cocina', 'STRÅLFENA', 'cocina', 'Cuillère en bois', 'Cooking spoon', 0.99, null, 'https://www.ikea.com/fr/fr/p/stralfena-cuillere-pour-cuisiner-bouleau-massif-20603288/', true, true, '✅ (123)', true),
  ('escurreplatos', 'FLUNDRA', 'cocina', 'Égouttoir à vaisselle', 'Dish drying rack', 3.99, null, 'https://www.ikea.com/fr/fr/p/flundra-egouttoir-a-vaisselle-blanc-40176950/', true, true, '✅ (67)', true),
  ('panos-cocina', 'RINNIG', 'cocina', 'Torchons', 'Tea towels', 3.99, null, 'https://www.ikea.com/fr/fr/p/rinnig-torchon-blanc-gris-fonce-a-motifs-20476346/', true, true, '✅ (763)', true),
  ('tabla-aptitlig', 'APTITLIG', 'cocina', 'Planche à découper', 'Chopping board', 2.99, null, 'https://www.ikea.com/fr/fr/p/aptitlig-planche-a-decouper-bambou-60233426/', true, true, '✅ (only 19)', true),
  ('pelador-vardagen', 'VARDAGEN', 'cocina', 'Éplucheur', 'Peeler', 3.99, null, 'https://www.ikea.com/fr/fr/p/vardagen-epluche-legumes-40324366/', true, true, '✅ (144)', true),
  ('abrelatas-koncis', 'KONCIS', 'cocina', 'Ouvre-boîtes', 'Can opener', 6.49, null, 'https://www.ikea.com/fr/fr/p/koncis-ouvre-boites-acier-inoxydable-00081534/', true, true, '✅ (only 4)', true)
on conflict (id) do update set
  sw = excluded.sw, category = excluded.category,
  name_fr = excluded.name_fr, name_en = excluded.name_en,
  real_price = excluded.real_price, ikea_url = excluded.ikea_url,
  at_velizy = excluded.at_velizy, livraison = excluded.livraison,
  velizy_note = excluded.velizy_note;
