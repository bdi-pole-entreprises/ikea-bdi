# The catalogue: adding, removing and changing products

Contents: where a product lives, choosing the year's catalogue, adding, removing, hiding, swapping, prices, kits, publishing, the final count.

## Where a product lives

| Place | What it decides |
|---|---|
| `deploy/catalog.json` | That the product exists: name, size, photo, category, order on the page |
| `deploy/images/` | Its photo |
| Supabase `products` | What the student PAYS, whether it is visible, its link and its stock |
| `supabase/migrations/` | That a new database has it too |
| The catalogue note of the project, if there is one | The list for people, with links and the reasons |

They are joined by the `id`. A product missing from one of them causes a silent error: the wrong price, or no line in the shopping list. `status.py` compares the first and the third.

The page reads the JSON and then lets the table win. SO A PRICE CHANGED ONLY IN THE JSON CHANGES NOTHING for the student.

## Choosing the catalogue of the year

Do it before the site opens. Once there are orders, the list is fixed: every change touches people who already paid.

1. Run `python .claude/skills/ikea-bdi-manager/scripts/ikea_check.py`. It takes about two minutes and names each product whose price moved, that left ikea.fr or that cannot be bought. Do it without signing in to IKEA, so as not to read a member's price.
2. Go through the marked ones with the person: new price, swap or remove.
3. Look at what sold little last time, in `orders_archive`. The three views do not see closed cycles:

```sql
select a->>'id' as product, sum((a->>'quantity')::int) as units, count(*) as people
  from public.orders_archive o cross join lateral jsonb_array_elements(o.items->'articles') a
 where o.cycle = '2026-27' group by 1 order by 2;
```

4. Apply the decisions with the sections below, all together, and publish once.

What has worked: one model and one colour per product, only the essential, everything available in ONE store. Two stores are two deliveries. Plates and bowls are not delivered to a home: they are collected in the store. There are no glasses, because the welcome pack brings cups.

## Adding a product

Ask for the IKEA France link. The rest comes out of it. Ask also whether it belongs to a kit.

1. DATA. `python .claude/skills/ikea-bdi-manager/scripts/ikea_check.py <url>` gives the price, the stock and the delivery. Open the page for the exact French name, the size and the colour. If the page and the stock data disagree about the delivery, believe the page.
2. PHOTO. `python .claude/skills/ikea-bdi-manager/scripts/product_photo.py <url> <name>.webp`. Open the photo and look at it.
3. ID: `<english-word>-<swedish-name>`, lower case, no accents: `mug-fargklar`, `chopping-board-finfordela`. It never changes afterwards, because the orders use it.
4. JSON. In `deploy/catalog.json`, copy the block of a similar product and change its values:

```json
{
  "id": "mug-fargklar",
  "cat": "kitchen",
  "sw": "FÄRGKLAR",
  "ikea_price": 2.99,
  "icon": "kitchen",
  "img": "images/taza-fargklar.webp",
  "url": "https://www.ikea.com/fr/fr/p/...-40478189/",
  "name": { "fr": "Mug", "en": "Mug" },
  "size": { "fr": "25 cl", "en": "25 cl" }
}
```

   - Look at a real block first: it is the model, and this one only explains it.
   - `ikea_price` is the ORIGINAL price of IKEA, with a point and no quotes. Never the price charged.
   - `cat`: `bedroom`, `lighting`, `living-room`, `bathroom` or `kitchen`.
   - The order of the file is the order on the page. `"pop": true` adds the "most ordered" badge.
   - `"wp": true` is only for what the welcome pack already brings.
   - `size` may be an empty text, but it must be there.
   - Commas between blocks, none after the last one, no comments.

5. DATABASE. Write a migration (`supabase.md`, "Migrations") and apply it:

```sql
insert into public.products
  (id, category, real_price, charged_price, livraison,
   velizy_availability, thiais_availability, evry_availability, active, ikea_url)
values
  ('mug-fargklar', 'kitchen', 2.99, greatest(1, round(2.99*2)/2), true,
   '196', '181', 'Not sold', true, 'https://www.ikea.com/fr/fr/p/...-40478189/')
on conflict (id) do update set
  category = excluded.category, real_price = excluded.real_price,
  charged_price = excluded.charged_price, livraison = excluded.livraison,
  velizy_availability = excluded.velizy_availability, thiais_availability = excluded.thiais_availability,
  evry_availability = excluded.evry_availability, active = excluded.active, ikea_url = excluded.ikea_url;
```

   The stock columns are text: the number of units, or `Not sold`.

6. Finish with "Publishing and counting".

## Removing a product

First, see whether somebody ordered it in this cycle:

```sql
select email, paid, order_confirmed from public.orders
 where items->'articles' @> '[{"id": "mug-fargklar"}]';
```

- NOBODY: delete its block in `catalog.json` and its id from any kit, delete its photo, and add a migration with `delete from public.products where id = '...';`.
- SOMEBODY: do not delete it. Hide it, and treat those orders one by one with `orders-and-payments.md`. If a product leaves the catalogue, the page drops it from an open basket the next time that student comes in.

Old orders keep their own copy of the name, the price and the link, so removing a product does not damage the archive.

## Hiding for a while

`update public.products set active = false where id = '...' returning id, active;`. It leaves the page, the kits and the open baskets at once, with no deploy. `true` brings it back.

## Swapping a product

- ANOTHER PRODUCT: remove the old one and add the new one with a NEW id. Never reuse an id for a different thing.
- THE SAME ONE IN ANOTHER COLOUR, at the same price: keep the id. Change `url`, `img` and `size` in the JSON, `ikea_url` in the table, and the photo. Leave the orders alone and tell the students.

## Prices

The price charged is IKEA's, rounded to the nearest 0.50 €, with a minimum of 1 €. On top goes the delivery fee, on the whole basket. That cushion covers the truck and the people who never come.

| Situation | What to change |
|---|---|
| Before opening, IKEA moved a price | `real_price` and `charged_price` in the table, `ikea_price` in the JSON, with a migration |
| Orders are open, IKEA moved a price | Only `corrected_price`. The page strikes the old price and shows the new one in red |
| Go back to the normal price | `corrected_price = null` |
| Change the fee or the cap | `delivery_fee_rate`, `max_per_person` in `settings`, and the two fallbacks of `index.html` |

With `corrected_price`, who has not paid pays the new price, and who has paid sees the difference on the page. Queries 12 and 12b of `supabase/queries.sql` list who owes and who is owed. That difference does not include the delivery fee.

## Kits and categories

`kits` in the JSON are lists of ids. Their price is the sum of the current prices. Every id must be a product on sale. A new category goes in `categories` and in the rows that use it.

## Publishing and counting

1. `python check_catalog.py`: it names what is wrong, or prints the number of products.
2. Look at the product on this computer, in both languages.
3. If prices or products changed, change `version` at the top of the JSON. It is saved in each order.
4. Publish `deploy/`: `netlify.md`. The table and the page must change together: right after the migration, deploy.
5. Run `status.py`: the products of the table and of the JSON must be the same.
6. Correct the number of products wherever a document gives it. The JSON has one entry more than products, the "no glasses" card, which has `"notice": true`.
