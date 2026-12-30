-- 30 12 2026: the VAGSJON bath towel sold is the 70x140 cm one, 206.091.34, at 4.99.
-- The size and the photo were already right; the link and the price were those of the 100x150 cm one, 306.091.43.
-- The stock is only a photo of that day: read it live before buying.
update public.products
   set real_price = 4.99,
       charged_price = 5,
       ikea_url = 'https://www.ikea.com/fr/fr/p/vagsjoen-serviette-de-bain-gris-fonce-20609134/',
       velizy_availability = '58',
       thiais_availability = '223',
       evry_availability = '287'
 where id = 'bath-towel-vagsjon';
