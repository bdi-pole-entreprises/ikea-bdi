# Everything that touches IKEA

One product goes through all of this: it is chosen, priced and shown, then added up, put in the cart, paid, received and claimed.
The same references, prices and stock serve every step, so what you find in one corrects the others.

In this file: "The catalogue", "The cart", "Buying, receiving and claiming".

## When to call another mode

| If | Read also |
|---|---|
| there is a choice of store, channel or truck to make | `planning.md` |
| the page has to be published, or a migration written | `website.md` |
| a product with orders disappears or changes price, and people are owed money | `students.md`, "Refunds" |
| somebody pays or leaves when the cart is full | `students.md` for their order, then back here: list, cart and `CHECK` again |


## The catalogue

### Where a product lives

| Place | What it decides |
|---|---|
| `deploy/catalog.json` | That the product exists: name, size, photo, category, order on the page |
| `deploy/images/` | Its photo |
| Supabase `products` | What the student PAYS, whether it is visible, its link and its stock |
| `supabase/migrations/` | That a new database has it too |
| The catalogue note of the project, if there is one | The list for people, with links and the reasons |

They are joined by the `id`. A product missing from one of them causes a silent error: the wrong price, or no line in the shopping list. `status.py` compares the first and the third.

The page reads the JSON and then lets the table win. SO A PRICE CHANGED ONLY IN THE JSON CHANGES NOTHING for the student.

### Choosing the catalogue of the year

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

### Adding a product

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

### Removing a product

First, see whether somebody ordered it in this cycle:

```sql
select email, paid, order_confirmed from public.orders
 where items->'articles' @> '[{"id": "mug-fargklar"}]';
```

- NOBODY: delete its block in `catalog.json` and its id from any kit, delete its photo, and add a migration with `delete from public.products where id = '...';`.
- SOMEBODY: do not delete it. Hide it, and treat those orders one by one with `students.md`, "Orders and payments". If a product leaves the catalogue, the page drops it from an open basket the next time that student comes in.

Old orders keep their own copy of the name, the price and the link, so removing a product does not damage the archive.

### Hiding for a while

`update public.products set active = false where id = '...' returning id, active;`. It leaves the page, the kits and the open baskets at once, with no deploy. `true` brings it back.

### Swapping a product

- ANOTHER PRODUCT: remove the old one and add the new one with a NEW id. Never reuse an id for a different thing.
- THE SAME ONE IN ANOTHER COLOUR, at the same price: keep the id. Change `url`, `img` and `size` in the JSON, `ikea_url` in the table, and the photo. Leave the orders alone and tell the students.

### Prices

The price charged is IKEA's, rounded to the nearest 0.50 €, with a minimum of 1 €. On top goes the delivery fee, on the whole basket. That cushion covers the truck and the people who never come.

| Situation | What to change |
|---|---|
| Before opening, IKEA moved a price | `real_price` and `charged_price` in the table, `ikea_price` in the JSON, with a migration |
| Orders are open, IKEA moved a price | Only `corrected_price`. The page strikes the old price and shows the new one in red |
| Go back to the normal price | `corrected_price = null` |
| Change the fee or the cap | `delivery_fee_rate`, `max_per_person` in `settings`, and the two fallbacks of `index.html` |

With `corrected_price`, who has not paid pays the new price, and who has paid sees the difference on the page. Queries 12 and 12b of `supabase/queries.sql` list who owes and who is owed. That difference does not include the delivery fee.

### Kits and categories

`kits` in the JSON are lists of ids. Their price is the sum of the current prices. Every id must be a product on sale. A new category goes in `categories` and in the rows that use it.

### Publishing and counting

1. `python check_catalog.py`: it names what is wrong, or prints the number of products.
2. Look at the product on this computer, in both languages.
3. If prices or products changed, change `version` at the top of the JSON. It is saved in each order.
4. Publish `deploy/`: `website.md`, "Publishing". The table and the page must change together: right after the migration, deploy.
5. Run `status.py`: the products of the table and of the JSON must be the same.
6. Correct the number of products wherever a document gives it. The JSON has one entry more than products, the "no glasses" card, which has `"notice": true`.


## The cart

Do it when the orders are closed and the payments are marked. Three parts, in this order. Each one ends with numbers that agree, or you do not go on.

### The two amounts

| Amount | What it is | Compare it with |
|---|---|---|
| WHAT THE BDI PAYS IKEA | Units by IKEA's price | The cart and the invoice |
| WHAT THE STUDENTS PAID | Units by the rounded price, plus the delivery fee | The bank and the cash box |

They are never equal: the difference pays the truck. In September 2026 they were 4550,17 and 4849,00 EUR.
If someone says "the cart does not match", ask first which of the two they compared.

### 1. The final list, from Supabase

```
python .claude/skills/ikea-bdi-manager/scripts/cart_list.py --without <ids> --minus <id=units> --out <temporary folder>/list.json
```

- It takes the PAID orders only, and says how many confirmed orders are left out because nobody paid them. Read that number to the person.
- `--without` and `--minus` are what is bought in another way: "The store and the channels".
- THE FIRST CHECK is inside: the lines against the units of each order, the list against the view `purchase_cart`, and the students' total against its parts. "The numbers agree" or it stops.
- It needs the CLI login. Without it, run `cart_list.py --sql`, paste that in the SQL Editor, save the result as a file and use `--file`.
- `--cycle <label>` rebuilds the list of a closed cycle.

Show the person the list, the units and the two amounts before you touch the cart.

### 2. Filling

With Claude in Chrome. It takes about a quarter of an hour for 50 products.

1. Open a new tab on https://www.ikea.com/fr/fr/shoppingcart/. The person signs in with the BDI's IKEA Family account. Say which name the page shows. Refuse the optional cookies if the page asks.
2. THE CART MUST BE EMPTY. If it is not, say what it holds and ask before you take anything out.
3. Paste the whole of `scripts/ikea_cart.js` in the page, once.
4. For each product of the list: load the page again, wait some seconds, and run

```js
eval(sessionStorage.cart); await ADD('30258913', 56)
```

- One product per call: a call dies after 45 seconds. Several products fit in one `browser_batch`, each with its own reload.
- ANY ANSWER OTHER THAN `ok`: reload, run `await READ()` and look whether the product is already there. A blind retry adds it twice.
- FÄRGKLAR MUGS ARE SOLD IN PAIRS ONLINE. An odd number is rounded UP without a word. `cart_list.py` stops you if it is odd.

By hand it is the same list, one reference at a time, in "Ajouter par la référence de l'article".

### 3. The second check, on the cart itself

Reload the page and give `CHECK` the content of `list.json`:

```js
eval(sessionStorage.cart); await CHECK({ "30258913": { "id": "plate-oftast", "units": 56, "price": 0.59 }, ... })
```

It compares, line by line and in both directions:

| It says | It means | Do |
|---|---|---|
| `MISSING` | It is in the list and not in the cart | `ADD` it |
| `EXTRA` | It is in the cart and nobody ordered it | Ask, then `SET(ref, 0)` |
| `UNITS` | The quantity is wrong | `SET(ref, <units of the list>)`: the target, never an increment |
| `PRICE` | IKEA charges another price today | Tell the person. "Prices" |
| `NO DELIVERY` | The truck cannot bring it | Take it out and collect it in the store |
| `TOTAL` | The sum of the cart is not the sum of the list | Correct the lines above first; what remains is a discount or a fee |
| `EVERYTHING AGREES` | Products, units and money are equal | Go on |

After ANY correction, reload and run `CHECK` again. A product in pairs has no `SET`: press its button "Augmenter la quantité de 2" or "Diminuer la quantité de 2", and read the value before each press.

Then check two things by eye: a screenshot of the summary, and three lines chosen at random against Supabase.

### Report to the person

Products, units, WHAT IKEA WILL CHARGE and what the students paid, each with its name. What is not in the cart and where it will be bought. What did not agree and how it was solved.

STOP THERE. Paying is theirs: "Paying".

### If something changes afterwards

The cart does not follow the database. A new payment, a withdrawal or a changed order means: `cart_list.py` again, `SET` or `ADD` on what moved, and `CHECK` again on the whole cart. Do the same on the day of the payment, because products run out while they wait in the cart.

### Tested

ADD, READ, SET and CHECK were tested on the real page in December 2026 with three products, right and wrong lists. The method filled the whole order of August 2026, 51 products.
IKEA can redraw the page. If a function stops finding things, look at the page and correct the script: buttons by their text or `aria-label`, never by coordinates.


## Buying, receiving and claiming

### The store and the channels

Choose ONE store that has almost everything: two stores are two deliveries. Run `python .claude/skills/ikea-bdi-manager/scripts/ikea_check.py` and compare its stock with the units of `cart_list.py`.
Codes: Vélizy 285, Thiais 432, Évry 082. For another store use `--stores`; the codes are in `localStorage['nav-sortedstores_FR']` on ikea.fr.

Decide with the person how each product travels:

| Channel | What | In the cart |
|---|---|---|
| Truck | Almost everything | Yes |
| Click & Collect, by car | The plates and bowls OFTAST: IKEA never delivers them | No: `--without plate-oftast,soup-plate-oftast,bowl-oftast` |
| Bought loose in the store | The odd FÄRGKLAR mug | No: `--minus mug-fargklar=1` |
| Not bought | What the BDI already has in its local | No: `--minus <id>=<units>` |

A product that cannot be bought anywhere is refunded: `students.md`, "Orders and payments".
Write down everything that you leave out of the cart, with its units: the cart will not remember it.

### Paying

The person pays, with the Treasurer beside them. Remind them:

- The bank's card limit takes days to raise. Ask one week before.
- The exact address of the storage room, a French phone, the BDI's billing data.
- A morning slot, about one week before the pickup day, and the room already booked.

THE SAME DAY, compare the confirmation email and the invoice with the cart: products can disappear when paying. The email says what comes by truck and what comes by post.

### Receiving

Prepare a table with reference, product, units on the truck, and an empty column to count. Leave out what comes by post or was bought in the store, so that it is not taken for a shortage.
Count before signing, photograph every page of the delivery note, and count again calmly. The second count is the one for the claim.
The claim goes to the store that sent the order, with the invoice, the delivery note and the IKEA Family code.
