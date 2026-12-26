# The catalogue

What is sold, and every fact about it: name, size, price, photo, link and stock.
USE THIS MODE ABOVE ALL BEFORE THE ANNOUNCEMENT, to fix the whole catalogue of the cycle at once.
From the first order on the list is fixed, because every change touches people who have already chosen or paid. Then this mode is only for exceptions: "Once there are orders".

In this file: "Fixing the catalogue before the announcement", "Once there are orders", "Where a product lives", "Adding a product", "Removing a product", "Hiding for a while", "Swapping a product", "Prices", "Kits and categories", "Publishing and counting".

## When to call another mode

| If | Read also |
|---|---|
| it is not clear what to sell, or from which store | `planning.md` |
| the page has to be published, or a migration written | `website.md` |
| a product with orders disappears or changes price, and people are owed money | `students.md`, "Orders and payments" |
| the cart is already full | `ikea.md`, "If something changes afterwards" |
| the catalogue is fixed, and the cycle has to go on | `cycle.md`, "Closing and opening" |

## Fixing the catalogue before the announcement

Do it with the site closed, some days before the announcement, and again on the day before it if more than a week has passed.
It ends when every product has all its facts checked and the person has said yes to the whole list.

1. ORDERS. Look whether the current cycle has any: `select count(*) from public.orders;`. If it is not 0, stop and go to "Once there are orders".
2. TODAY AT IKEA. Run `python .claude/skills/ikea-bdi-manager/scripts/ikea_check.py`. It takes about two minutes and names each product whose price moved, that left ikea.fr or that cannot be bought. Do it without signing in to IKEA, so as not to read a member's price.
3. WHAT SOLD LAST TIME, in `orders_archive`. The three views do not see closed cycles:

```sql
select a->>'id' as product, sum((a->>'quantity')::int) as units, count(*) as people
  from public.orders_archive o cross join lateral jsonb_array_elements(o.items->'articles') a
 where o.cycle = '2026-27' group by 1 order by 2;
```

4. DECIDE WITH THE PERSON, in one table: the marked products and the ones that sold little, each with your recommendation, which is keep, new price, swap or remove. Then ask what they want to add.
   What has worked: one model and one colour per product, only the essential, everything available in ONE store. Two stores are two deliveries. Plates and bowls are not delivered: the team buys them in the store, with a car. There are no glasses, because the welcome pack brings cups.
5. APPLY everything together, in one migration and one edit of `catalog.json`, with the sections below. Write also the stock of today in the three columns of `products`, and the new `version`.
6. CHECK EVERY FACT of every product, not only of the ones that changed:

| Fact | It is right when |
|---|---|
| Name and size | They are the ones of the page of IKEA, in French and in English |
| Price of IKEA | `real_price`, `ikea_price` and ikea.fr are the same |
| Price charged | It follows "Prices", and `corrected_price` is empty |
| Photo | It shows that product, in that colour |
| Link | It opens that product on ikea.fr |
| Store | The chosen store has it, or it is written how it will be bought |
| Category and kits | It is where a student would look for it, and each kit holds only products on sale |

7. GATE: THE CATALOGUE IS FIXED. All of these, or it is not:
   - `ikea_check.py` marks nothing, or each mark has a decision;
   - `check_catalog.py` gives no error, and `status.py` finds the same products in the table and in the JSON;
   - the person has seen the whole list, with size, price of IKEA and price charged, and has said yes;
   - it is published, and the live page shows it in both languages.
8. Say it clearly: "The catalogue is fixed: N products. From the announcement on, nothing is added". Then go back to `cycle.md`: the rehearsal and the announcement come after this, never before.

## Once there are orders

Do not add products or change the list to please a request: each one reopens the stock, the page and the message.

| It happens | Do |
|---|---|
| IKEA moves a price | Only `corrected_price`: "Prices" |
| A product runs out | "Hiding for a while". Who ordered it is refunded, or takes the same one in another colour: "Swapping a product" |
| A product has to leave for good | "Removing a product", case SOMEBODY |
| The photo or a text is wrong | Correct it in the JSON and publish. The orders are not touched |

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

5. DATABASE. Write a migration (`website.md`, "Migrations") and apply it:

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
- SOMEBODY: do not delete it. Hide it, and treat those orders one by one with `students.md`, "Orders and payments". If a product leaves the catalogue, the page drops it from an open basket the next time that student comes in.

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
4. Publish `deploy/`: `website.md`, "Publishing". The table and the page must change together: right after the migration, deploy.
5. Run `status.py`: the products of the table and of the JSON must be the same.
6. Correct the number of products wherever a document gives it. The JSON has one entry more than products, the "no glasses" card, which has `"notice": true`.
