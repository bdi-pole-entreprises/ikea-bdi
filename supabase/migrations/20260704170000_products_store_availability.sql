-- 04 07 2026: per-store availability (Vélizy, Thiais, Evry) and column cleanup.
-- 1) name_fr and name_en are dropped: the names live in index.html (PRODUCTS), they were not needed here.
-- 2) The Thiais and Evry columns are added, in parallel with the Vélizy ones.
-- 3) The availability of the 44 products is refreshed with the IKEA API data
--    (stores Vélizy 285, Thiais 432, Evry-Villabé 082) of [[04 07 2026]]. Stock changes
--    daily: this is the snapshot of that day. The site does not use these fields (only price/url/active),
--    they are a reference for managing the order from the Table Editor.

alter table public.products drop column if exists name_fr;
alter table public.products drop column if exists name_en;

alter table public.products add column if not exists at_thiais boolean;
alter table public.products add column if not exists thiais_note text;
alter table public.products add column if not exists at_evry   boolean;
alter table public.products add column if not exists evry_note  text;

update public.products as p set
  at_velizy   = v.at_velizy,
  velizy_note = v.velizy_note,
  at_thiais   = v.at_thiais,
  thiais_note = v.thiais_note,
  at_evry     = v.at_evry,
  evry_note   = v.evry_note,
  livraison   = v.livraison
from (values
  ('sabana-bajera', true, '✅ (301)', true, '✅ (116)', true, '✅ (1)', true),
  ('almohada', true, '✅ (44)', true, '✅ (147)', true, '✅ (118)', true),
  ('edredon-ligero', false, '❌ Not sold', true, '✅ (174)', true, '✅ (182)', true),
  ('funda-nordica', true, '✅ (10)', true, '✅ (57)', true, '✅ (24)', true),
  ('lampara-tertial', true, '✅ (33)', true, '✅ (31)', true, '✅ (79)', true),
  ('lampara-svallet', true, '✅ (154)', true, '✅ (421)', true, '✅ (86)', true),
  ('mesa-lack', true, '✅ (12)', true, '✅ (74)', true, '✅ (125)', true),
  ('regleta', false, '❌ Not sold', true, '✅ (595)', true, '✅ (101)', true),
  ('regleta-2', true, '✅ (120)', true, '✅ (596)', true, '✅ (116)', true),
  ('tendedero', true, '✅ (17)', true, '✅ (74)', true, '✅ (58)', true),
  ('cesto-slibb', true, '✅ (53)', true, '✅ (160)', true, '✅ (148)', true),
  ('perchas', true, '✅ (679)', true, '✅ (1232)', true, '✅ (1493)', true),
  ('gancho-enudden', true, '✅ (315)', true, '✅ (255)', true, '✅ (210)', true),
  ('cajas-skubb', true, '✅ (85)', true, '✅ (892)', true, '✅ (465)', true),
  ('alfombra-bano', true, '✅ (172)', true, '✅ (171)', true, '✅ (223)', true),
  ('toalla', true, '✅ (49)', true, '✅ (22)', true, '✅ (424)', true),
  ('toalla-pequena', true, '✅ (45)', true, '✅ (93)', true, '✅ (74)', true),
  ('papelera', false, '❌ Not sold', true, '✅ (907)', true, '✅ (879)', true),
  ('escobilla', true, '✅ (194)', true, '✅ (686)', true, '✅ (330)', true),
  ('ganchos-tisken', true, '✅ (326)', true, '✅ (245)', true, '✅ (191)', true),
  ('cesta-tisken', true, '✅ (98)', true, '✅ (400)', true, '✅ (701)', true),
  ('estanteria-vesken', true, '✅ (154)', true, '✅ (72)', true, '✅ (73)', true),
  ('bayetas-pepprig', true, '✅ (99)', true, '✅ (332)', true, '✅ (154)', true),
  ('recogedor-pepprig', true, '✅ (347)', true, '✅ (844)', true, '✅ (513)', true),
  ('cuchillos-snitta', true, '✅ (398)', true, '✅ (246)', true, '✅ (1298)', true),
  ('cuchillo-stjarnstor', true, '✅ (21)', true, '✅ (103)', true, '✅ (69)', true),
  ('tenedores-martorp', true, '✅ (49)', true, '✅ (108)', true, '✅ (190)', true),
  ('cucharas-fornuft', true, '✅ (61)', true, '✅ (102)', true, '✅ (255)', true),
  ('escurrecubiertos-ordning', true, '✅ (572)', true, '✅ (232)', true, '✅ (568)', true),
  ('plato-llano', true, '✅ (794)', true, '✅ (2958)', true, '✅ (3091)', false),
  ('plato-hondo', true, '✅ (1162)', true, '✅ (2181)', true, '✅ (800)', false),
  ('bol-oftast', true, '✅ (2174)', true, '✅ (1775)', true, '✅ (1852)', false),
  ('taza-vardera', true, '✅ (197)', true, '✅ (58)', true, '✅ (270)', true),
  ('tuppers-pruta', true, '✅ (99)', true, '✅ (130)', true, '✅ (34)', true),
  ('sarten-annons', true, '✅ (126)', true, '✅ (269)', true, '✅ (125)', true),
  ('sarten-middagsmat', true, '✅ (46)', true, '✅ (78)', true, '✅ (74)', true),
  ('escurridor', true, '✅ (157)', true, '✅ (113)', true, '✅ (490)', true),
  ('hervidor-vattentat', false, '❌ Not sold', true, '✅ (16)', true, '✅ (29)', true),
  ('cuchara-cocina', true, '✅ (114)', false, '❌ Not sold', false, '❌ Not sold', true),
  ('escurreplatos', true, '✅ (60)', true, '✅ (120)', true, '✅ (152)', true),
  ('panos-cocina', true, '✅ (743)', true, '✅ (1628)', true, '✅ (874)', true),
  ('tabla-aptitlig', true, '✅ (9)', true, '✅ (312)', true, '✅ (75)', true),
  ('pelador-vardagen', true, '✅ (138)', true, '✅ (120)', true, '✅ (188)', true),
  ('abrelatas-koncis', true, '✅ (3)', true, '✅ (92)', true, '✅ (86)', true)
) as v(id, at_velizy, velizy_note, at_thiais, thiais_note, at_evry, evry_note, livraison)
where p.id = v.id;
