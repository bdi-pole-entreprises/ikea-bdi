-- 24 12 2026: the catalogue of February 2027, checked on ikea.fr that day. 49 products.
-- Two prices went down, and two products left ikea.fr: the two-socket KOPPLA and the GUBBRORA spatula.
-- The flat OFTAST plate stays: IKEA still sells it, and it was only out of stock.
update public.products set real_price = 3.99, charged_price = 4 where id = 'cutlery-set-mopsig';
update public.products set real_price = 7.99, charged_price = 8 where id = 'frying-pan-middagsmat';
delete from public.products where id in ('power-strip-2-koppla', 'spatula-gubbrora');

-- The stock of that day, only as a photo: read it live before buying.
update public.products p
   set velizy_availability = s.v, thiais_availability = s.t, evry_availability = s.e
  from (values
  ('fitted-sheet-dvala', '42', '0', '87'),
  ('pillow-sandgrasmal', '25', '186', '50'),
  ('light-duvet-sandgrasmal', 'Not sold', '152', '63'),
  ('duvet-cover-angslilja', '9', '18', '25'),
  ('desk-lamp-tertial', '56', '62', '139'),
  ('desk-lamp-svallet', '58', '163', '79'),
  ('led-bulb-solhetta', '9', '1441', '932'),
  ('side-table-lack', '15', '82', '164'),
  ('power-strip-6-koppla', 'Not sold', '383', '291'),
  ('drying-rack-frost', '20', '72', '58'),
  ('drying-rack-jall', '70', '115', '76'),
  ('laundry-basket-slibb', '41', '196', '63'),
  ('hangers-spruttig', '522', '1251', '2249'),
  ('door-hook-enudden', '359', '162', '183'),
  ('storage-boxes-skubb', '161', '729', '291'),
  ('bath-mat-alstern', '11', '31', '73'),
  ('bath-towel-vagsjon', '43', '14', '249'),
  ('hand-towel-vagsjon', '26', '78', '156'),
  ('bin-fniss', 'Not sold', '696', '1037'),
  ('toilet-brush-bolmen', '187', '790', '545'),
  ('suction-hooks-tisken', '134', '75', '164'),
  ('suction-basket-tisken', '0', '1', '0'),
  ('shelf-vesken', '54', '137', '35'),
  ('microfibre-cloths-pepprig', '8', '494', '43'),
  ('dustpan-brush-pepprig', '133', '370', '270'),
  ('cleaning-kit-pepprig', '15', '32', '0'),
  ('dustpan-broom-vindsikt', '0', '53', '43'),
  ('knives-snitta', '68', '1214', '2456'),
  ('knives-fordubbla', 'Not sold', '108', '128'),
  ('forks-dragon', '8', '35', '0'),
  ('spoons-fornuft', '98', '324', '221'),
  ('cutlery-drainer-ordning', '593', '542', '396'),
  ('cutlery-set-mopsig', '99', '445', '604'),
  ('plate-oftast', '0', '0', '0'),
  ('soup-plate-oftast', '608', '1895', '858'),
  ('bowl-oftast', '777', '2745', '1608'),
  ('mug-fargklar', '0', '180', '181'),
  ('food-containers-pruta', '28', '87', '21'),
  ('pot-annons', '118', '186', '163'),
  ('frying-pan-middagsmat', '17', '103', '63'),
  ('colander-uppfylld', '0', '0', '916'),
  ('kettle-vattentat', 'Not sold', '9', '12'),
  ('cooking-spoon-stralfena', '141', 'Not sold', 'Not sold'),
  ('dish-drainer-flundra', '71', '48', '187'),
  ('tea-towels-rinnig', '756', '1147', '950'),
  ('chopping-board-aptitlig', '107', '313', '102'),
  ('chopping-board-finfordela', '850', '936', '381'),
  ('peeler-vardagen', '44', '115', '63'),
  ('can-opener-koncis', '47', '39', '115')
) as s(id, v, t, e)
 where p.id = s.id;
