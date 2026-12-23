# ORDERS REPORT GENERATOR

Reference for `build_orders_report.py`, the script that turns `deploy/admin.html` plus the live Supabase database into one self-contained interactive HTML file. This is the document the script's header comment points to. Read it before changing the script.

Written 03 08 2026, rewritten 12 08 2026 when the report stopped being a page of its own. The script and this document live together in `DEPLOYMENT FILES IKEA x BDI/reports/`, which is working material and is never published (only `deploy/` is).

## The report IS the admin page, with its database frozen inside it

THERE IS NO SECOND INTERFACE, and that is the design. The script reads `deploy/admin.html` from disk at build time, rewrites five anchors in it and writes the result. Change the admin page and the next run carries the change: no template to update, no CSS to copy, no tab that exists in one and not in the other.

THAT REPLACED `reports/template.html`, deleted on 12 08 2026 after Óscar asked for the old report to be discarded completely ("es feísimo, no está actualizado, no tiene exactamente la interfaz que quiero"). It had been written on 03 08 2026 with four tabs (Overview, People, Payments, Products) and its own rounded, dark-mode-aware look. The admin page merged People and Payments into Orders on 04 08 2026 and the report never followed, which is exactly the drift that having two pages guarantees. Do not recreate it.

WHAT THE REPORT IS FOR, now as before: a snapshot that opens with no connection, no sign-in and no database, worth having on a phone in a room where the wifi is bad. It goes stale the moment someone marks a pickup online, which is the normal condition of any snapshot here.

## How to run it

```
python "DEPLOYMENT FILES IKEA x BDI/reports/build_orders_report.py"
```

EVERY RUN WRITES THE SAME PAGE TWICE, on purpose: to `~/Downloads/ikea_orders_report.html` (the one to open and look at, overridable with `--out`) and to `IKEA orders report.html` at the project folder root. At the end of each cycle that copy is frozen and renamed `IKEA orders report YYYY-YY.html`, and the frozen one is what the project note links as the reference. They are written from the same string in the same command, so they cannot drift apart; that is what makes two copies acceptable here. Requires Node (for `npx`) and nothing else; the script uses only the Python standard library.

BOTH COPIES ARE PRIVATE. They embed the emails, phones, room numbers and observations of everyone who ordered. Never publish either, never drop one in `deploy/`, never send one to the students.

IT IS RERUNNABLE AS OFTEN AS WANTED. Everything is re-queried and rewritten from scratch; there is no cache, no incremental state and no partial update. The vault copy is a SNAPSHOT, not a source: it says what the database held the last time the script ran, and the database is always the truth. If a figure in it disagrees with Supabase, the file is simply old; run the script again.

## The five anchors, and why the build stops when one moves

The script edits a file it does not own. Each edit is a string match, and each one is asserted with the number of occurrences it expects, so a rewritten admin page fails the build with a message naming the anchor instead of quietly shipping a broken report. `sub()` is that assertion; do not soften it.

| Anchor in `deploy/admin.html` | What it becomes | Why |
|---|---|---|
| the `<script src="...supabase-js@2">` tag | the frozen payload plus a stub of the client | the whole page then runs offline, untouched |
| `</head>` | a stylesheet that hides everything that writes | no marking buttons, no gate, no session |
| `<title>IKEA x BDI — admin</title>` | the report's own title | it is not the admin page |
| `<span class="tag-admin">Admin</span>` | `Snapshot` | the yellow tag says which of the two you are looking at |
| the `IDLE` constant, empty in the live page | the same constant holding `snapshot of DD MM YYYY HH:MM, read-only` | the live page says nothing while all is well (20 09 2026); the snapshot says what it is and from when |

Plus one generic rule, which needs no anchor: every `src="assets/..."` becomes a data URI. An asset added to the admin page later is inlined by itself.

THE COUNT IS THE POINT, NOT THE PRESENCE, and it was proved on the day the anchors were written. The header comment added to `admin.html` to explain them spelled the closing head tag out literally, so it matched twice and the build stopped. Had the assertion only checked that the anchor existed, the stylesheet would have been injected into that COMMENT, where it does nothing, and the report would have shipped with its marking buttons on the screen and no error anywhere. An anchor rarely disappears; what happens is that a second one appears and the first match is the wrong one. THAT IS WHY THE COMMENT IN `admin.html` DESCRIBES THE FIVE ANCHORS IN PROSE AND NEVER QUOTES THEM.

## The stub, which is the whole trick

The admin page talks to `window.supabase`. The script defines that object itself, before the page's own script runs, and answers the four things the page asks of it:

- `auth.getSession()` returns a session, so the gate never appears and `afterSignIn()` runs on load.
- `rpc('is_admin')` returns true, so the page opens.
- `from(t).select()` returns the frozen rows of `orders` or of `products`, and an empty list for any other table. IT RETURNS A PROMISE, NOT A QUERY BUILDER, so the admin page must never chain a filter after `select()`: a `.eq()` would throw here and the report would paint nothing. That is why the page reads `orders_archive` whole and picks the cycle in the browser (20 09 2026).
- THE REPORT HAS NO CYCLE TABS, and needs no rule to hide them: the payload has no `orders_archive`, the stub answers it with an empty list, and the page hides the row while no closed cycle exists. The report is the current cycle only; a closed year keeps the report frozen on the day it closed.
- EVERY OTHER `rpc` IS REFUSED, with a message pointing at the live admin page.

Nothing else in the page changes. `normalise()`, `buildBreakdown()`, `decorate()`, `paintTop()` and `view()` all run exactly as they do online, which is why the report needs no rendering code of its own. The ten-second poll keeps running against the stub; it reads the same frozen JSON, sees no change and repaints nothing.

READ-ONLY IS ENFORCED TWICE. The stylesheet hides `.oc-foot` and `.mark`, so the two marking buttons and the per line problem tick (a checkbox that is a `.mark` too, since 31 08 2026) are not on the screen, while the `tr.bad` row tint deliberately STAYS, so the snapshot shows which lines failed without being able to mark one; and the stub refuses the write, so a click forced through the DOM would fail with the page's own "Not saved" toast. Who has collected their bundle is `orders.collected_at`, written from https://bdi-ikea-shop.netlify.app/admin.html and from nowhere else. DO NOT REINTRODUCE A MARKING BUTTON HERE: two registers that can disagree are worse than one, and the offline copy is exactly the one that would go stale. This was learnt the hard way on 04 08 2026, when the report briefly kept its own pickup marks in the file plus localStorage; a browser cannot write to the file it was opened from, so the marks reached nobody, and the design was replaced the same day.

## Where the data comes from, and why this way

The script shells out to the Supabase CLI:

```
npx supabase@2.109.1 db query --linked -f <temp.sql>
```

run with `cwd` set to `DEPLOYMENT FILES IKEA x BDI/`, which is the folder linked to the project (`supabase/.temp/project-ref`, ref `xinswzdzrwwnuritoyor`).

THIS IS THE POINT OF THE DESIGN: the CLI authenticates through the Management API with the account token Óscar stored with `npx supabase login`, and runs as the `postgres` role, which sees every row and bypasses RLS. So the script needs NO database password, NO `service_role` key and NO `.env` file. There is no secret to store, to leak or to rotate. A psycopg2 or supabase-py version of this script would have needed one, which is why neither is used. It is the same mechanism CLAUDE.md documents for running SQL against the live database.

The SQL goes in a UTF-8 temporary FILE, never inline. On Windows the shell mangles accented names and the euro sign; the file avoids it. Same rule as every SQL run in this project.

The CLI prints a banner line before its JSON, so the script parses from the first `{`. Its JSON wrapper is `{"boundary": ..., "rows": [...], "warning": ...}`; the payload is `rows[0]["payload"]`.

## The payload is two tables, raw

One query builds one `jsonb` object with two keys, `orders` and `products`, each `to_jsonb` of the whole table. That is exactly what the admin page's `fetchAll()` asks for with `select *`, and it is the whole contract: give the page what it would have got online.

SO NOTHING IS AGGREGATED HERE ANY MORE. Until 12 08 2026 the query flattened the money out of `items` in SQL and read the two summary views; the admin page does both in the browser (`normalise()` and `buildBreakdown()`), so `purchase_breakdown` and `purchase_totals` are no longer read by this script at all. One less place for the two pages to disagree.

IT FOLLOWS THE SCHEMA, not a frozen list of columns. `to_jsonb` takes every column the tables have AT THE MOMENT OF THE RUN, so a column added later arrives in the payload, is printed in each card's detail under "other database fields" and becomes searchable, with nothing to edit here. What still needs a hand is PROMOTING a new field to a first-class place, and that is done in `deploy/admin.html`, not here; see "Extending it".

LEGACY ROWS: an order saved in the old format has `items` as an ARRAY instead of an object. There is one such row in the database. `normalise()` gives it `has_articles = false`, zero money and no lines, so it appears as an empty cart instead of breaking anything.

THE PRODUCTS TAB COUNTS EVERYBODY, not only the paid orders, because it is built from all the orders in the payload. Since 12 08 2026 the IKEA cart is filled from `public.purchase_cart`, which is filtered by `paid`. When every order is paid the two agree, as they do today at 51 lines, 897 units and 4313,63 €; when one is not, the report shows more units than the cart holds and that gap IS the unpaid orders. Do not "fix" one figure against the other.

## What the page shows

Whatever `deploy/admin.html` shows. Its three tabs (Orders, Products, Summary), its filter chips, its search box, its expandable order cards with the copy buttons, its light-only square-cornered IKEA look. That page is documented in `CLAUDE.md`, section "The admin page, and the permission model behind it"; this document does not restate it, because a restatement is a copy that goes stale.

The differences are only the five anchors above: the title, the yellow tag reads Snapshot, the status line gives the generation date instead of claiming to poll, there is no sign-in and no signed-in address, and nothing can be marked.

## `--selftest`, and what each half can and cannot see

RUN IT AFTER EDITING THE SCRIPT OR `deploy/admin.html`. It touches no database and prints one line per half.

- `selftest ok`, the string half. It builds a page from a fake payload carrying a column that does not exist in the table and a flagged problem line (`issue_ids`), and asserts that the column reaches the page, that `payment_method`, `collected_at` and `issue_ids` reach it, that no placeholder was left behind, that the embedded JSON cannot close the `<script>` early, that the file depends on no CDN and left no `src="assets/"` behind, and that the report keeps no state of its own.
- `render check ok`, the half that actually RUNS the page, in headless Chrome, loaded over `file://` because that is how the report is really opened. It injects a probe that reads the finished page back into `document.title`: how many KPI boxes, order cards and product cards painted, whether the gate is visible, whether any marking button computes to anything other than `display:none`, whether a forced write was refused, whether clicking a tab actually switches it, and whether anything threw. Then it reads the painted DOM for the test name, the payment method label, the pickup chip, the product id and the problem chip of the flagged line.

WHY THE PROBE EXISTS AND STRING MATCHING DOES NOT SUFFICE: a JavaScript error, a stub answering the wrong shape, a stylesheet that stopped hiding the buttons and a `replaceState` that throws on `file://` all leave every string assertion passing. The probe is the only thing that sees them.

THE THREE FAILURE MODES WERE PROVOKED ON PURPOSE on 12 08 2026 before any of this was trusted: the read-only stylesheet dropped, the stub made to accept writes, and a JavaScript error introduced. All three were caught with the right message. If you change the check, break it again on purpose; a check that has never failed proves nothing.

WHAT NEITHER HALF CHECKS IS HOW IT LOOKS. They prove the page runs, paints and refuses to write, not that the layout is right. Both CSS bugs of 03 08 2026 rendered perfectly well and were only caught by looking. So after touching the CSS of the admin page, still open both the page and a freshly generated report in a browser.

IF NO CHROME IS FOUND the render half prints `render check SKIPPED` and returns success, so on a machine without a browser the check degrades instead of failing. When you see that line, open the report by hand.

## Extending it

- A NEW COLUMN, A NEW FILTER, A NEW TAB, A NEW KPI: all of it is done in `deploy/admin.html`, and the report inherits it on the next run. That is the point of the rewrite; do not add rendering here.
- A NEW ASSET on the admin page: nothing to do, `src="assets/..."` is inlined generically.
- SOMETHING THE REPORT MUST NOT INHERIT (a second writing button, a live-only widget): add it to the injected stylesheet, and add an assertion to the probe so it stays hidden.

## Gotchas

- The script runs `npx`, so the first run of a session downloads the CLI and takes a while. Later runs are fast. The version is PINNED to `2.109.1` on purpose; the CLI will keep announcing a newer one, which is not a reason to bump it.
- THE FILE IS ABOUT 930 KB, up from 233 KB (927 267 bytes on 12 08 2026; it moves a little with the data). About 650 KB of that is the base64 of `assets/bdi-logo.png`, a 476 KB image displayed 38 px tall. It opens instantly from disk, so it was left alone and marked in the code; if it ever matters, resize the source asset rather than adding an image dependency to this script.
- If the CLI answers with an authentication error, the account token expired: Óscar has to run `npx supabase login` in a REAL terminal, since the interactive flow needs a TTY that Claude Code does not provide.
- The Supabase free project PAUSES after inactivity between the year's two cycles. A paused project makes the query fail; it is resumed from the dashboard.
- THERE IS STILL NO PAYMENT DATE COLUMN. The nearest thing is `updated_at`, the last change to the ROW, which the page labels "Last change" for that reason. It is also not a reliable trace on the paid rows since the `payment_method` backfill of 03 08 2026 overwrote it; see `CLAUDE.md`, section "the `orders_touch` trap".
