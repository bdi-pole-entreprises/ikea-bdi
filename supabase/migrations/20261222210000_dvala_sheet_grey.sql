-- 22 12 2026: the DVALA fitted sheet is the grey one, 006.212.50.
-- The white one lost every channel on 18 08 2026 and the link was changed by hand in the live
-- table, so a database built only from these files still pointed to the white sheet. Same price.
update public.products
   set ikea_url = 'https://www.ikea.com/fr/fr/p/dvala-drap-housse-gris-00621250/'
 where id = 'fitted-sheet-dvala';
