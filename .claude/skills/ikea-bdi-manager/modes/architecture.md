# How the site is built

Contents: files, constants, tables, views, functions, who can do what, how an order moves, traps.

## Files

`deploy/` is the only copy of the site, and exactly what gets published. Never keep a second copy.

- `index.html`: the whole page, CSS and JS included. French by default, English optional; texts in the object `I18N`.
- `catalog.json`: `version`, `categories`, `kits`, `products`.
- `admin.html`: the team's page. It holds no data: everything arrives after a sign-in.
- `images/`: product photos. `assets/`: logos and the hero photo.

Outside `deploy/`, never published: `supabase/` (migrations, `queries.sql`, `reset_cycle.sql`), `reports/`, `check_catalog.py`, `start-server.bat`, `.claude/`.

The only dependency is `supabase-js` v2, loaded from a CDN. Do not add a framework or a build step.

## Constants to know

In `deploy/index.html`:

| Name | What it is |
|---|---|
| `SUPABASE_URL`, `SUPABASE_ANON` | The project and its PUBLIC key. The same two are in `admin.html` and must be equal |
| `DEADLINE` | Always `null`. It is filled from `settings.deadline`. Never write a date there |
| `MAX_PER_PERSON`, `DELIVERY_FEE_RATE` | Fallbacks of `settings`, for when the database is silent. Keep them equal to it |
| `PAY_IBAN`, `PAY_BENEFICIARY`, `PAY_REF_PREFIX` | What the payment screen prints |
| `HOW`, `FAQS` | Fallbacks of the tables `how_steps` and `faqs` |
| `ICONS` | Line drawings for products without a photo. `check_catalog.py` has the same list |

`admin.html` has the full address of the public page in its `Site` link, and `reports/build_orders_report.py` names the admin page in a message. Change both when the address changes. `status.py` reads the address from that link.

## Tables

| Table | Holds | Written by |
|---|---|---|
| `orders` | One row per student of the cycle in progress. Key `user_id` | The student, and the BDI in some columns |
| `orders_archive` | The orders of the closed cycles: `cycle`, `archived_at`, then the columns of `orders` | The reset |
| `settings` | One row: `deadline`, `max_per_person`, `delivery_fee_rate` | The BDI |
| `products` | One row per product: prices, stock, link, visibility | The BDI |
| `how_steps`, `faqs` | The texts of the page, `_fr` and `_en`. `{MAX}` and `{RATE}` are replaced by the page | The BDI |
| `admins` | The emails that can open the admin page | The BDI |

Columns of `orders`:

| Column | Meaning | Who writes it |
|---|---|---|
| `email`, `name`, `items`, `profile` | Who and what. `items` is JSON | The page |
| `order_confirmed` | "My order is final". It locks that student's page | The student |
| `phone`, `room`, `arrival_date` | Copies of `profile`, generated | Nobody |
| `paid`, `payment_method`, `"Observations"` | Money. `payment_method` is `transfer`, `cash` or empty | The BDI, in Supabase |
| `collected_at`, `cash_in_safe_at`, `issue_ids` | The three marks of the pickup day | The admin page |

`"Observations"` has a capital letter, so every query must put it between double quotes.

`items` holds `articles` (each with `id`, `quantity`, `price_ikea`, `price_charged`, `subtotal`, `url`), `total_units`, `subtotal_charged`, `delivery_fee`, `total_charged`, `total_ikea` and `catalog_version`. The prices are frozen when the student saves, so a later price change never rewrites an order.

## Views, for reading only

| View | The question it answers |
|---|---|
| `purchase_cart` | What do we BUY? Paid orders only |
| `purchase_breakdown` | What did people ORDER? Every order, paid or not |
| `purchase_totals` | One row: people, units, money, margin |

## Functions

`is_admin()` compares the email of the signed-in person with `admins`.
`set_collected`, `set_cash_in_safe` and `set_item_issue` write the three marks. Each asks `is_admin()` again and takes `p_cycle`: empty for `orders`, a label for that cycle in the archive.

## Who can do what

The page cannot protect anything, because anyone can edit it or call the API by hand. The database decides:

- A student sees and edits only their own row, and only before `settings.deadline` (Row Level Security).
- `paid`, `payment_method`, `"Observations"` and the three marks have NO grant, so the web cannot write them.
- `admins` has RLS on and no policy: nobody reads it through the API.
- An admin reads every order through an extra policy. Policies add up, so it does not weaken the first.
- The three views have their `select` revoked. A view ignores RLS, so without the revoke the public key would read all the orders.
- A stranger can call the marking functions, and they refuse from inside.

After ANY change to a policy, a grant, a view or a function: run `status.py`, and then this check, which must return 1 row for a student and not all of them. Use the email and id of a real student account that is not an admin, and change nothing:

```sql
begin;
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"<user_id>","email":"<email>","role":"authenticated"}', true);
select count(*) from public.orders;
rollback;
```

## How an order moves

1. The student types an email and receives a six-digit code. A new account gets the "Confirm signup" email, a known one the "Magic link" email.
2. They fill in five mandatory fields. Those identify the order, because any email address is accepted.
3. The basket saves itself, 0.8 seconds after each change.
4. They tick "I confirm my order". The page locks and shows the amount, the IBAN and the reference.
5. They pay in euros and send the bank's proof in private to the VP Rel'Ent.
6. The BDI sets `paid`. The student sees "Payment received".

The cap and the confirmation lock are only in the page. The closing date is enforced by the database.

## Traps

- NO CATALOGUE, NO SIGN-IN, on purpose. If `catalog.json` fails to load, the page blocks the sign-in. Otherwise it would drop every line of a saved basket and save it empty.
- EVERY UPDATE ON `orders` REWRITES `updated_at`, by the trigger `orders_touch`. That is right for one real edit. For a bulk correction, disable it first and enable it after, or the real dates are lost for good.
- A NEW COLUMN IN `orders` GOES INTO `orders_archive` TOO, in the same migration and at the end. The reset copies by position.
- A NEW VIEW OVER `orders` NEEDS ITS REVOKE from `anon` and `authenticated`.
- THE REPORT IS MADE FROM `admin.html`, through five strings that the script replaces. After editing `admin.html`, run `python reports/build_orders_report.py --selftest`. Never chain a filter after `select()` in that page: the report would come out empty.
- SQUARE CORNERS, LIGHT MODE ONLY, the IKEA blue and yellow: the two pages share one look.
