# CLAUDE.md: the IKEA x BDI order site

The reasons behind each decision of this project, for whoever changes it with Claude Code.
HOW to do each task is in the skill `.claude/skills/ikea-bdi-manager/`; this file says WHY things are the way they are. When both speak of a step, the skill rules.

THIS FILE IS PUBLIC, like the whole repository. It names roles, never people: no student, no payer, no amount tied to a person. Keep it that way.

## What it is

Twice a year, for September and for February, the BDI of CentraleSupélec buys IKEA products for the new international students in one single order. Each student chooses on the site, confirms, pays by bank transfer and collects a bundle during integration week. The site replaced a Google Form and an Excel file.

It is a static page (`deploy/index.html`, inline CSS and JS, no build) that reads its products from `deploy/catalog.json` and talks directly to Supabase. `deploy/admin.html` is the team's page. Netlify publishes `deploy/` and nothing else.

## Conventions

- Everything in the project is written in English: files, comments, commits, notes and the `Observations` of the database. The site itself is bilingual, French and English.
- No em dashes. Dates in the documents as `DD MM YYYY`.
- IKEA references are written bare, 302.589.13, never as code: they are numbers to copy into IKEA's search.
- No framework and no build. The only dependency is `supabase-js` v2, by CDN.
- ONE COPY OF THE SITE, inside `deploy/`. It is the folder served locally and the folder published. There used to be a second copy, which is how you edit one, test it and publish the other. Do not recreate it.

## The decisions, and why

- NO SERVER OF OUR OWN. A static page plus Supabase is free at this scale and leaves nothing to maintain between two teams.
- THE EMAIL IS THE IDENTITY. One email, one row of `orders` (primary key `user_id`), so duplicates are impossible.
- A CODE BY EMAIL, NO PASSWORD. The page takes codes of 6 to 8 digits, because a new Supabase project sends 8.
- ANY VALID ADDRESS IS ACCEPTED. A rule that asked for a school address locked out students who could not open that mailbox yet. What identifies an order is the profile, whose five fields are mandatory.
- THE BROWSER IS NEVER TRUSTED. Anyone can read the page's code or call the API by hand, so the real rules are the Row Level Security policies: each student sees and edits only their own row, and only before the closing. A wrong policy is the biggest risk of the project.
- THE PUBLISHABLE KEY (`sb_publishable_...`) is public by design and goes in the constant `SUPABASE_ANON` of both pages. THE SECRET KEYS (`sb_secret_...`, `service_role`) bypass every protection and never leave the dashboard.
- THE CLOSING DATE LIVES IN ONE PLACE, `settings.deadline`. The policies enforce it, and the countdown only shows it, in Paris time. `DEADLINE` starts as `null` in `index.html`: never write a date there. After touching the countdown, test a REOPENING too, not only a closing.
- PRICES CARRY A CUSHION: IKEA's price rounded to the nearest half euro, with a minimum of 1 €. The order freezes the price that the student accepted, so a later change never rewrites it.
- THE CHARGED PRICE IS `products.charged_price`, in the database. `ikea_price` in `catalog.json` is IKEA's own price and never what the student pays. The page falls back to the JSON only if the table cannot be read.
- NO CATALOGUE, NO SIGN-IN. If `catalog.json` does not load, `init()` shows an error and sets `sb = null`. Keep that: `sanitizeCart()` drops every unknown product, so signing in with an empty catalogue would empty a saved order.
- OWN PHOTOS, never linked from IKEA, whose addresses break.
- THE 5 % FEE AND THE 300 € CAP come from `settings`. The cap is a help on the page, and the database does not enforce it.
- CONFIRMING LOCKS THE ORDER, and the payment details appear only after it. The lock is on the page, not in the database. The box is ticked by the student, never by the team, while the site is open.
- THE BANK ACCOUNT IS THE SAME EVERY YEAR. `PAY_REF_PREFIX` and the WhatsApp link do change with the cycle.

## The weakest links, to check first

1. The delivery of the codes. The built-in sender of Supabase is only for tests, so the project needs its own SMTP, and a higher hourly limit for the day of the announcement.
2. The access rules, above.
3. A free Supabase project PAUSES when nobody uses it. The page still shows the products, but nobody can sign in. Open the dashboard before each cycle. Since 29 12 2026 a daily task outside this repository reads the project so that it does not pause; it is on the personal account of who built the site, so a next team does not inherit it.
4. Prices and stock move at IKEA. Check them live before opening and before buying.

## The money

- TWO AMOUNTS THAT ARE NEVER MIXED: what the BDI pays IKEA, and what the students pay the BDI.
- ONLY PAID ORDERS ARE BOUGHT. The cart comes from the view `purchase_cart`, which is `purchase_breakdown` with `where o.paid`. It is a separate view because a filter that people had to remember was forgotten once, and an unpaid order reached the cart. `purchase_breakdown` is what people ordered; `purchase_cart` is what we buy.
- `paid` IS THE ACCOUNTING FACT, and it can be true before the money is in the account: for someone who pays in cash on arrival, or who sent a valid proof. `cash_in_safe_at` is the physical fact, and neither is derived from the other.
- A PROOF COUNTS if its amount matches the order to the cent, or if it carries the reference of the order. The row then says in `Observations` that the money is not visible yet, and that text is deleted when it arrives.
- `Observations` IS READABLE BY ITS STUDENT through the API. Never write there who else paid, only "a relative".
- A LIST OF PAYMENTS FOR THE STUDENTS' GROUP carries no amounts and no names of payers.
- IF THE BASKET CHANGES after paying, the order is recalculated with its fee. IF ONLY A PRICE CHANGES, the difference is taken on the products alone, without the fee. The test is whether what is delivered has changed.
- Any change of a paid order before the purchase also changes the IKEA cart, which does not move by itself.
- Refunds go back in cash at the pickup. A product out of stock is refunded, and only swapped for the same one in another colour at the same price.

## IKEA

- ALL THE PRODUCTS COME FROM ONE STORE, because two stores are two deliveries.
- A channel is read live, never from the `*_availability` columns, which are a photo of one day.
- THE PLATES, SOUP PLATES AND BOWLS ARE NEVER DELIVERED: they are bought apart in the store, with a car. `cart_list.py` keeps them out of the cart by itself (`STORE_ONLY`), because an option that people had to remember would be forgotten one day.
- FÄRGKLAR IS SOLD ONLINE IN PAIRS, and the cart rounds an odd number up in silence. Order the even number below, and buy the last one in the store.
- A delivery can be split between the truck and the post. A line that is absent from the truck's note may be in the post; a line that came incomplete is what you claim.
- When you swap a line in the cart, add the new one first and remove the old one after. Then check the whole cart again.

## The database

The schema is `supabase/migrations/`, and it rebuilds everything on an empty project. Tables, columns, views and functions are described in the skill, `modes/website.md`. What must survive any change:

- `paid`, `payment_method`, `Observations`, `collected_at`, `cash_in_safe_at` and `issue_ids` HAVE NO GRANT for the students. That is what stops someone from marking their own order as paid or collected.
- The marks of the admin page go through `set_collected()`, `set_cash_in_safe()` and `set_item_issue()`, which are `security definer` and check `is_admin()` themselves.
- `admins` has RLS on and NO policy, so nobody reads or writes it through the API. Adding an admin is one row, from the dashboard.
- A VIEW OVER `orders` BYPASSES ITS POLICIES, because it runs as its owner. Revoke `select` from `anon` and `authenticated` on every new one.
- A CLOSED CYCLE MOVES to `orders_archive`, so every figure of the current one starts at zero with no change of code. A migration that adds a column to `orders` adds it to `orders_archive` in the same file, at the end.
- A BULK UPDATE ON `orders` DISABLES THE TRIGGER `orders_touch` FIRST and enables it after. Otherwise every row loses its real `updated_at`, and it cannot be recovered. It happened.
- `supabase/reset_cycle.sql` is not a migration, on purpose: `db push` must never run it. Do its dry run first.
- After any change of an access rule, test it AS A STUDENT: they must see exactly one row. Seeing that an admin sees them all proves nothing.

## The admin page and the offline report

- `admin.html` HOLDS NO DATA, so its address can be public. Everything arrives after the sign-in, and the database decides who sees what.
- It asks for the data every ten seconds instead of using Realtime: fewer moving parts on the one day that it has to work.
- THE OFFLINE REPORT IS THE ADMIN PAGE with its data frozen inside, built by `reports/build_orders_report.py`. There is no second interface to maintain. The script replaces five pieces of text of `admin.html` and stops if one is missing. Run it with `--selftest` after you edit either file.
- THE REPORT IS READ-ONLY, because two registers of who has collected would end up disagreeing.
- The report holds the emails, phones and rooms of everybody. Never put it in `deploy/`, in this repository or in a message.

## Design

IKEA blue `#0058A3`, yellow `#FFDB00`, ink `#111418`, paper `#F5F3EE`. Square corners everywhere, light mode only, no colour per category. Both pages share it. Keep the rule `[hidden]{display:none !important}`.

## Working on it

- `start-server.bat` opens the page on this computer. It does not load from a double click on the HTML file. Close the server afterwards: an old one that stays alive answers with an old page.
- After every edit of the catalogue, `python check_catalog.py`. `catalog.json` holds 50 entries and 49 products: the extra one is the "No glasses" card.
- Netlify rewrites a link and adds some tags to the published pages, so they are never identical to the files. The skill's `status.py` knows the difference.
- `page_test.py`, of the skill, tests the pages with a simulated database, and `supabase/test_rules.sql` tests the rules on the real one and undoes itself. They are two because the page cannot prove a rule, and the database cannot prove a screen.
- A push does not publish the site.
- A change is finished when the skill, this file and `README.md` say the same as the code.
