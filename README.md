# BDI IKEA purchase: cart website

Repository: https://github.com/bdi-pole-entreprises/ikea-bdi

```
git clone https://github.com/bdi-pole-entreprises/ikea-bdi.git
```

THE EASIEST WAY TO WORK ON IT is to open [Claude Code](https://claude.com/claude-code) in this folder and ask in plain words.
The skill in `.claude/skills/ikea-bdi-manager/` loads by itself and knows every task, from installing it on new accounts to filling the IKEA cart.

THIS REPOSITORY IS PUBLIC. No personal data of a student ever enters it: no export, no report, no name.
THE HANDOVER REPORT, which explains the whole operation, is `BDI-IKEA-Order-Handover-Report.pdf`, in this folder. It is generated outside the repository, so do not edit it here.
The documents that this file places "one level up" (the orders reports, the notes) are private and are not here.
A push does not publish the site.

Website for the BDI's IKEA collective purchase for the new international students,
in September and in February. It replaces the old Google Form. Published on Netlify.

The frontend is `index.html` (inline CSS and JS, no build or frameworks), which reads the products
from `catalog.json`. It is connected to Supabase for OTP-code authentication and order saving. The only
dependency is `supabase-js` v2 by CDN.

## What it does

- Catalogue of 49 products for the February 2027 cycle, with official IKEA photos,
  prices rounded to 0.5 (minimum 1 €), category filters and stacking one-click kits.
  No links to the IKEA product pages (the links live in the vault note
  `IKEA catalogue for the BDI incoming students 2026-27`).
- Total = subtotal + delivery fee (5% by default), with a breakdown in the cart,
  and a per-order maximum (300 € by default) that blocks adding beyond it with a warning.
  Both the fee and the cap are read from the Supabase `settings` table.
- Cart with automatic saving to Supabase, a floating mini cart always visible, a small
  red delete button per line and an empty-cart button (with a two-click confirmation).
- Identification by a code of 6 to 8 digits sent to the email (no accounts). ANY VALID ADDRESS is
  accepted since 18 08 2026, which reverses the CS-only restriction of 12 07 2026: the order
  is identified by the name in the mandatory profile, not by the domain of the address. Only
  the shape of the address is checked, so the send button stays disabled until the field could
  receive a code, and the notice above it says the CS address is the preferred one and asks
  for a real address. Mandatory personal
  details after the first login. The user then confirms the order (which locks it and
  commits them to come and collect), pays by transfer, and the BDI confirms receipt, upon
  which a green confirmation appears in the student's cart.
- The "how it works" section and the FAQ are editable from Supabase (`how_steps`, `faqs`).
- Bilingual FR/EN (French by default if the browser is francophone).
- Countdown and closing: the closing date, the per-person maximum and the delivery fee
  rate rule from Supabase's `settings` table (a SQL update changes them without touching
  code); RLS enforces the real closing on the server.
- Editable prices: a `products` table in Supabase holds each product's real price, charged
  price, IKEA link and availability. The site reads it on load and overrides the prices of
  `catalog.json`, so prices can be changed from the Table Editor without touching code (with a safe
  fallback to the `catalog.json` prices if the table cannot be read). Since 06 07 2026 the `charged_price`
  column is filled for every product (it was empty and the site computed the rounding on the
  fly), so the price actually charged is stored and edited in the database, next to the real
  price. To change what a product is charged, edit its `charged_price`.

## How to run it locally

Double-click `start-server.bat`, or, from inside `deploy/`:

```
python -m http.server 8791
```

and open `http://127.0.0.1:8791/`. The server must serve `deploy/`, which is where the
site lives, so what you test locally is byte for byte what gets published.

## Structure

`deploy/` IS THE SITE, and the only copy of it. It holds everything that gets published
and nothing else, so it can be dragged to Netlify as it is, with no copying step:

- `deploy/index.html`: the page (styles, i18n, auth, cart), with
  an `Admin` button in the topbar that opens the admin page.
- `deploy/catalog.json`: the catalogue (version, categories, kits and products). Its
  `ikea_price` is the original IKEA price, not the price charged, which is `charged_price` in Supabase. Edit it to change a
  product, then run `python check_catalog.py`. If it does not load, the page shows an error and
  nobody can sign in, so that a saved order is never emptied.
- `deploy/admin.html`: the BDI's admin page, served at `/admin.html` (and at `/admin`, Netlify's
  pretty URL), reachable from the `Admin` button of the public page. Live view of every order,
  the register of who has collected their bundle during integration week, and since 31 08 2026
  the register of which product lines failed (a per line problem tick, `orders.issue_ids`).
  Since 20 09 2026 a row of cycle tabs shows the closed cycles kept in `orders_archive`, with the
  same three marks; it opens on the most recent cycle. Its URL is public but the
  file holds NO data: it fetches everything from Supabase after a sign-in, and the RLS policies of
  migration `20260804120000` decide what an account is allowed to see. Publishing it is therefore
  safe; what would not be safe is publishing the generated report of `reports/`, which embeds
  everyone's personal data.
- `deploy/images/*.webp`: product photos (640 px, from each IKEA page's og:image).
- `deploy/assets/`: logos and the hero photo.

Everything OUTSIDE `deploy/` is working material that must never be published:

- `supabase/`: schema migrations (the only source of the schema), `queries.sql` (exploitation queries), `email_templates/` (the email with the code)
  `test_rules.sql`, which tests the access rules and the figures and undoes itself,
  and `reset_cycle.sql`, the once-a-cycle script that archives the closed cycle into `orders_archive`
  and empties `orders` for the new one.
- `reports/`: `build_orders_report.py`, which builds one self-contained interactive HTML report of
  the whole database (orders, payments, shopping list), plus its reference
  `ORDERS REPORT GENERATOR.md`. SINCE 12 08 2026 THE REPORT IS `deploy/admin.html` ITSELF, read
  from disk and given a frozen snapshot instead of a database, so there is no report page to
  maintain and its former `template.html` was deleted. Every run writes the SAME html twice, to
  `~/Downloads/ikea_orders_report.html` and to `IKEA orders report.html` at the project folder
  root. At the end of each cycle that copy is frozen as `IKEA orders report YYYY-YY.html`, which
  is the one the project note links. Both carry personal data and are private:
  neither is ever published nor dropped in `deploy/`.
- The original 3-file frontend `_frontend-v1/` was deleted on 06 07 2026, and the February cycle
  leftovers (an old, unrelated `catalog.json`, `tools/`, the loose `q_*.sql` queries) on 22 12 2026.
- `check_catalog.py`: checks `deploy/catalog.json` and counts its products. `start-server.bat` runs it.
- `.claude/skills/ikea-bdi-manager/`: the skill with which Claude Code runs the whole operation. `SKILL.md` has
  the routing table, `modes/` eight general modes that call each other, `messages.md` the models of the emails and messages of a cycle, and `scripts/` seven small programs. Start with
  `python .claude/skills/ikea-bdi-manager/scripts/status.py`, which checks everything and changes nothing.
- `CLAUDE.md` (the reasons behind each decision, which Claude Code reads by itself), `README.md`, `start-server.bat` and `.gitignore`.

UNTIL 02 08 2026 THERE WAS A SECOND COPY of `index.html`, `images/` and `assets/` at this
folder's root, and `deploy/` was regenerated from it before each publish. It was unified
that day, on Óscar's instruction, because the two copies were byte-identical and the
arrangement invited a silent failure: edit one copy, test it, drag the other, and you
publish the old version while looking for the bug in code you already fixed. Do not
recreate that second copy. Edit `deploy/` directly.

Since 08 07 2026 the Supabase database also has two admin-only views, `purchase_breakdown`
and `purchase_totals`: the aggregated shopping list per product and the global totals, always
current, readable only from the dashboard (the reasons are in `CLAUDE.md`).

Since 12 08 2026 there is a third, `purchase_cart`, which is `purchase_breakdown` filtered by
`paid`. It is THE ONLY view the IKEA cart is built and verified from, because only paid orders
are bought. Same revoke, same dashboard-only access.

The reasons behind each decision are in `CLAUDE.md`, in this folder. The change history is the one of the commits.
