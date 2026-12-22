-- 04 07 2026: rebuild of the products table with the definitive schema.
-- It goes in a new migration (180000) because 170000 already counted as applied on the remote
-- (it added Thiais/Evry and dropped name_fr/name_en); the CLI identifies migrations by their
-- version number, so rewriting 170000 would not have re-applied it. This 180000 rebuilds
-- the whole table from scratch, so it leaves the final schema whatever the previous state was.
-- Changes requested by Óscar:
--   * IDs in English, kebab-case, always ending in the Swedish name / IKEA identifier
--     (e.g. bath-mat-alstern, pillow-sandgrasmal). The Swedish name already lives in the id.
--   * The sw column is dropped (redundant with the id) and so are name_fr / name_en
--     (the names live in index.html).
--   * The at_velizy / at_thiais / at_evry booleans are replaced by three availability
--     columns holding the unit count from the IKEA API: velizy_availability,
--     thiais_availability, evry_availability (the number of units, or 'Not sold').
--     ASCII-only values on purpose: the supabase CLI on Windows corrupts UTF-8 emoji.
--   * ikea_url becomes the last column of the table.
--   * The new SOLHETTA product is added (ampoule LED E27). Total: 45 products.
-- The site only reads id, real_price, charged_price, ikea_url and active: the rest is a reference
-- for managing the order from the Table Editor. The stock figures are the snapshot of [[04 07 2026]].
-- The whole table is rebuilt (it is reference data, not user data).

drop table if exists public.products cascade;

create table public.products (
  id                   text primary key,          -- <english-descriptor>-<swedish-name>, matches index.html
  category             text,
  real_price           numeric not null,          -- real IKEA France price
  charged_price        numeric,                    -- charged price; null => the site computes it
  active               boolean not null default true,
  livraison            boolean,                    -- available for delivery
  updated_at           timestamptz not null default now(),
  velizy_availability  text,                       -- units at Velizy (285), or 'Not sold'
  thiais_availability  text,                       -- units at Thiais (432), or 'Not sold'
  evry_availability    text,                       -- units at Evry-Villabe (082), or 'Not sold'
  ikea_url             text,                        -- link to the IKEA France product page (last column)
  constraint products_real_price_nonneg check (real_price >= 0),
  constraint products_charged_price_nonneg check (charged_price is null or charged_price >= 0)
);

-- Public read (the site uses the anon key); writes only from the dashboard/service_role.
alter table public.products enable row level security;
drop policy if exists products_read on public.products;
create policy products_read on public.products for select using (true);
grant select on public.products to anon, authenticated;

-- Keep updated_at current (reuses the function from the init).
drop trigger if exists products_touch on public.products;
create trigger products_touch before update on public.products
  for each row execute function public.touch_updated_at();

insert into public.products
  (id, category, real_price, charged_price, livraison, velizy_availability, thiais_availability, evry_availability, active, ikea_url)
values
  ('fitted-sheet-dvala', 'dormitorio', 7.99, null, true, '301', '116', '1', true, 'https://www.ikea.com/fr/fr/p/dvala-drap-housse-blanc-00357226/'),
  ('pillow-sandgrasmal', 'dormitorio', 4.49, null, true, '44', '147', '118', true, 'https://www.ikea.com/fr/fr/p/sandgraesmal-oreiller-00544884/'),
  ('light-duvet-sandgrasmal', 'dormitorio', 6.99, null, true, 'Not sold', '174', '182', true, 'https://www.ikea.com/fr/fr/p/sandgraesmal-couette-legere-00594869/'),
  ('duvet-cover-angslilja', 'dormitorio', 19.99, null, true, '10', '57', '24', true, 'https://www.ikea.com/fr/fr/p/aengslilja-housse-de-couette-et-1-taie-blanc-50608915/'),
  ('desk-lamp-tertial', 'iluminacion', 9.99, null, true, '33', '31', '79', true, 'https://www.ikea.com/fr/fr/p/tertial-lampe-de-bureau-gris-fonce-50355395/'),
  ('desk-lamp-svallet', 'iluminacion', 3.99, null, true, '154', '421', '86', true, 'https://www.ikea.com/fr/fr/p/svallet-lampe-de-bureau-gris-fonce-blanc-70358487/'),
  ('led-bulb-solhetta', 'iluminacion', 1.99, null, true, '77', '2141', '1384', true, 'https://www.ikea.com/fr/fr/p/solhetta-ampoule-led-e27-470-lumen-globe-opalin-50591482/'),
  ('side-table-lack', 'salon', 6.99, null, true, '12', '74', '125', true, 'https://www.ikea.com/fr/fr/p/lack-table-dappoint-blanc-30514791/'),
  ('power-strip-6-koppla', 'salon', 11.99, null, true, 'Not sold', '595', '101', true, 'https://www.ikea.com/fr/fr/p/koppla-bloc-multiprise-6pr-interrupteur-blanc-20412024/'),
  ('power-strip-2-koppla', 'salon', 1.99, null, true, '120', '596', '116', true, 'https://www.ikea.com/fr/fr/p/koppla-multiprise-2-prises-blanc-60412022/'),
  ('drying-rack-frost', 'salon', 24.99, null, true, '17', '74', '58', true, 'https://www.ikea.com/fr/fr/p/frost-sechoir-interieur-exterieur-blanc-40244831/'),
  ('laundry-basket-slibb', 'salon', 5.99, null, true, '53', '160', '148', true, 'https://www.ikea.com/fr/fr/p/slibb-panier-a-linge-blanc-70612723/'),
  ('hangers-spruttig', 'salon', 3.5, null, true, '679', '1232', '1493', true, 'https://www.ikea.com/fr/fr/p/spruttig-cintre-noir-20317079/'),
  ('door-hook-enudden', 'salon', 3.99, null, true, '315', '255', '210', true, 'https://www.ikea.com/fr/fr/p/enudden-patere-pour-porte-blanc-60251665/'),
  ('storage-boxes-skubb', 'salon', 4.99, null, true, '85', '892', '465', true, 'https://www.ikea.com/fr/fr/p/skubb-rangement-6-pieces-blanc-00428549/'),
  ('bath-mat-alstern', 'bano', 6.99, null, true, '172', '171', '223', true, 'https://www.ikea.com/fr/fr/p/alstern-tapis-de-bain-blanc-00447350/'),
  ('bath-towel-vagsjon', 'bano', 7.99, null, true, '49', '22', '424', true, 'https://www.ikea.com/fr/fr/p/vagsjoen-drap-de-bain-gris-fonce-30609143/'),
  ('hand-towel-vagsjon', 'bano', 2.99, null, true, '45', '93', '74', true, 'https://www.ikea.com/fr/fr/p/vagsjoen-serviette-de-toilette-gris-fonce-00609149/'),
  ('bin-fniss', 'bano', 1.99, null, true, 'Not sold', '907', '879', true, 'https://www.ikea.com/fr/fr/p/fniss-poubelle-blanc-40295439/'),
  ('toilet-brush-bolmen', 'bano', 1.49, null, true, '194', '686', '330', true, 'https://www.ikea.com/fr/fr/p/bolmen-porte-brosse-wc-blanc-40574435/'),
  ('suction-hooks-tisken', 'bano', 3.99, null, true, '326', '245', '191', true, 'https://www.ikea.com/fr/fr/p/tisken-crochet-avec-ventouse-blanc-70381275/'),
  ('suction-basket-tisken', 'bano', 4.99, null, true, '98', '400', '701', true, 'https://www.ikea.com/fr/fr/p/tisken-panier-a-ventouse-blanc-40381253/'),
  ('shelf-vesken', 'bano', 9.99, null, true, '154', '72', '73', true, 'https://www.ikea.com/fr/fr/p/vesken-etagere-blanc-40307866/'),
  ('microfibre-cloths-pepprig', 'bano', 1.49, null, true, '99', '332', '154', true, 'https://www.ikea.com/fr/fr/p/pepprig-chiffon-microfibres-20575638/'),
  ('dustpan-brush-pepprig', 'bano', 1.99, null, true, '347', '844', '513', true, 'https://www.ikea.com/fr/fr/p/pepprig-pelle-et-balayette-gris-10527087/'),
  ('knives-snitta', 'cocina', 4.99, null, true, '398', '246', '1298', true, 'https://www.ikea.com/fr/fr/p/snitta-couteau-noir-00287295/'),
  ('office-knife-stjarnstor', 'cocina', 2.99, null, true, '21', '103', '69', true, 'https://www.ikea.com/fr/fr/p/stjaernstoer-couteau-doffice-acier-inoxydable-gris-fonce-30598489/'),
  ('forks-dragon', 'cocina', 3.99, null, true, '49', '108', '190', true, 'https://www.ikea.com/fr/fr/p/dragon-fourchette-acier-inoxydable-00515527/'),
  ('spoons-fornuft', 'cocina', 2.49, null, true, '61', '102', '255', true, 'https://www.ikea.com/fr/fr/p/foernuft-cuillere-acier-inoxydable-90428489/'),
  ('cutlery-drainer-ordning', 'cocina', 2.99, null, true, '572', '232', '568', true, 'https://www.ikea.com/fr/fr/p/ordning-egouttoir-a-couverts-acier-inoxydable-30011832/'),
  ('plate-oftast', 'cocina', 0.59, null, false, '794', '2958', '3091', true, 'https://www.ikea.com/fr/fr/p/oftast-assiette-blanc-30258913/'),
  ('soup-plate-oftast', 'cocina', 0.59, null, false, '1162', '2181', '800', true, 'https://www.ikea.com/fr/fr/p/oftast-assiette-creuse-blanc-00318942/'),
  ('bowl-oftast', 'cocina', 0.59, null, false, '2174', '1775', '1852', true, 'https://www.ikea.com/fr/fr/p/oftast-bol-blanc-80258915/'),
  ('mug-fargklar', 'cocina', 2.99, null, true, '197', '58', '270', true, 'https://www.ikea.com/fr/fr/p/faergklar-tasse-mat-vert-40478189/'),
  ('food-containers-pruta', 'cocina', 6.99, null, true, '99', '130', '34', true, 'https://www.ikea.com/fr/fr/p/pruta-boite-de-conservation-17-pieces-vert-10597099/'),
  ('pot-annons', 'cocina', 6.99, null, true, '126', '269', '125', true, 'https://www.ikea.com/fr/fr/p/annons-faitout-avec-couvercle-verre-acier-inoxydable-80298474/'),
  ('frying-pan-middagsmat', 'cocina', 9.99, null, true, '46', '78', '74', true, 'https://www.ikea.com/fr/fr/p/middagsmat-poele-revetement-anti-adherent-acier-inoxydable-00545218/'),
  ('colander-uppfylld', 'cocina', 1.49, null, true, '157', '113', '490', true, 'https://www.ikea.com/fr/fr/p/uppfylld-passoire-vert-vif-60521945/'),
  ('kettle-vattentat', 'cocina', 19.99, null, true, 'Not sold', '16', '29', true, 'https://www.ikea.com/fr/fr/p/vattentaet-bouilloire-acier-inoxydable-noir-20239595/'),
  ('cooking-spoon-stralfena', 'cocina', 0.99, null, true, '114', 'Not sold', 'Not sold', true, 'https://www.ikea.com/fr/fr/p/stralfena-cuillere-pour-cuisiner-bouleau-massif-20603288/'),
  ('dish-drainer-flundra', 'cocina', 3.99, null, true, '60', '120', '152', true, 'https://www.ikea.com/fr/fr/p/flundra-egouttoir-a-vaisselle-blanc-40176950/'),
  ('tea-towels-rinnig', 'cocina', 3.99, null, true, '743', '1628', '874', true, 'https://www.ikea.com/fr/fr/p/rinnig-torchon-blanc-gris-fonce-a-motifs-20476346/'),
  ('chopping-board-aptitlig', 'cocina', 2.99, null, true, '9', '312', '75', true, 'https://www.ikea.com/fr/fr/p/aptitlig-planche-a-decouper-bambou-60233426/'),
  ('peeler-vardagen', 'cocina', 3.99, null, true, '138', '120', '188', true, 'https://www.ikea.com/fr/fr/p/vardagen-epluche-legumes-40324366/'),
  ('can-opener-koncis', 'cocina', 6.49, null, true, '3', '92', '86', true, 'https://www.ikea.com/fr/fr/p/koncis-ouvre-boites-acier-inoxydable-00081534/');
