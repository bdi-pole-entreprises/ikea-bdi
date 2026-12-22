---
name: ikea-bdi-manager
description: "Runs the BDI's IKEA order site from end to end: Supabase (database, sign-in codes, admins), Netlify (publishing, rollback), the catalogue (add, remove or swap products, check prices and stock on ikea.fr), opening, closing or resetting a cycle, payments, the shopping list and the IKEA cart, the distribution and its offline report, helping the team decide (dates, storage, truck, fee, rules, logistics), installing everything from scratch on new accounts, and repairs. Use it for ANY request about the IKEA order, the IKEA x BDI website, its admin page or its database, in any language and even when no tool is named: 'add a product', 'quita este producto del catálogo', 'abre el pedido hasta el domingo', 'who has not paid?', 'mark these people as paid', 'sácame la lista de la compra', 'publica la página', 'the code does not arrive', 'nobody can sign in', 'prepare the February cycle', 'hand this over to the next team'."
---

# IKEA x BDI manager

Twice a year, in September and February, the BDI of CentraleSupélec buys IKEA products for the new international students in one single order.
Each student chooses on a website, pays by bank transfer and collects a bundle during integration week.
This skill runs the technical side of that operation, for people who may never have programmed.

Answer in the language of the person, in plain words. Do the technical work yourself, and say what you did and what you checked.
Everything you write INTO the project (files, notes, database observations) is in English.

`<CODE>` is the folder that holds `deploy/`, `supabase/` and this skill's `.claude/`. Run every command from there.

## The pieces

| Piece | What it is |
|---|---|
| `deploy/index.html` + `deploy/catalog.json` | The students' page and its list of products |
| `deploy/admin.html` | The team's page: orders, pickups, figures |
| Supabase | The database, the six-digit sign-in codes and the access rules |
| Netlify | The host. It publishes `deploy/` and nothing else |
| `reports/` | Builds one HTML file with all the orders, readable offline |

There is no server and no build step. The page talks to Supabase directly, so the rules that protect the data live in the database.

## Before any work

0. If `<CODE>` is a git repository, run `git status` and `git pull`, so you work on the latest version and see what someone left unfinished.
1. Run `python .claude/skills/ikea-bdi-manager/scripts/status.py`. It needs no login and changes nothing. It tells whether the site is up, open or closed, in step with the files, and whether the data is protected.
2. Find the task in the routing table and read its mode. Do not work from memory: several steps fail in silence, and the mode says which.
3. If a `CLAUDE.md` exists in the folder above `<CODE>`, it holds the reasons behind each decision. Read the part you are going to change.

## Routing table

Each task has its own mode, a file in `modes/`. Match what the person says with a row, READ THAT FILE, and only then act.
One request can need two rows: "remove the lamp and publish it" is the catalogue and Netlify. Read both.
If no row fits, read `modes/architecture.md` and say what you are going to do before you do it.
Say in one line which mode you use, so that the person learns what they can ask for.

| Mode | It does | It starts with phrases like | It is not |
|---|---|---|---|
| `modes/architecture.md` | Explains how the site works; changes the page, a table or an access rule | "how does this work?", "cambia un texto de la página", "add a field to the profile", "who can see the orders?" | A text of the FAQ or of "How it works" is a cell in Supabase: `supabase.md` |
| `modes/setup.md` | Installs everything on new accounts, connects a computer, hands over to the next team | "set this up from scratch", "conecta mi ordenador", "we have new accounts", "hand this over" | Opening a cycle on accounts that already work is `close-and-open-cycle.md` |
| `modes/supabase.md` | Runs SQL, writes migrations, makes backups, wakes the project, changes the sign-in emails and the FAQ | "run this query", "haz una copia de seguridad", "Supabase is paused", "cambia la FAQ", "change the email with the code" | Marking payments is `orders-and-payments.md` |
| `modes/netlify.md` | Publishes the site, undoes a publication, changes its address | "publica la página", "deploy", "vuelve a la versión anterior", "change the web address" | A price, a date or an FAQ needs no publication |
| `modes/catalogue.md` | Adds, removes, hides or swaps products, changes prices, checks prices and stock on ikea.fr, chooses the year's catalogue | "add this product: <link>", "quita la lámpara", "IKEA ha subido el precio de la sartén", "is everything still on sale?" | The quantities to buy are `ikea-cart.md` |
| `modes/close-and-open-cycle.md` | Closes a cycle for good and opens the next one, by gates that must pass: archive, reset, values of the year, rehearsal, opening | "cierra el ciclo", "prepare the February cycle", "abre el ciclo nuevo", "empty the orders", "vamos a hacer el ensayo" | Moving the date of a cycle in progress is `dates-and-deadline.md` |
| `modes/decisions.md` | Helps the team choose: the calendar, the store, the storage, the truck, the fee, the rules, the pickup day and its groups. Facts, options, one recommendation | "hazme el calendario", "¿qué día repartimos?", "is a truck worth it this time?", "¿subimos la fee?", "the truck is late, what do we do?" | Carrying out what they decided is the mode of that task |
| `modes/dates-and-deadline.md` | Sets or moves the deadline, lets a late person in, adds admins, follows the open weeks | "cierra los pedidos el domingo a las 20:00", "let this person order late", "añade a Ana como admin", "who has not confirmed?" | Correcting one order is `orders-and-payments.md` |
| `modes/orders-and-payments.md` | Marks payments, lists who has not paid, reopens or corrects an order, refunds, closes the accounts | "these transfers arrived", "¿quién falta por pagar?", "she wants to change her order", "how much do we owe Paul?" | What the BDI pays IKEA is `ikea-cart.md` |
| `modes/ikea-cart.md` | Takes the final quantities from Supabase, fills the IKEA cart and checks it twice: nothing missing, nothing extra, the money right | "llena el carrito de IKEA", "sácame la lista de la compra", "check that the cart is right", "do the numbers agree?" | It never pays |
| `modes/purchase-and-delivery.md` | Channels and store, paying, the invoice, receiving the truck, claims | "what comes by truck?", "check this invoice", "prepárame la hoja para contar", "faltan cosas en la entrega" | The pickup of the students is `distribution.md` |
| `modes/distribution.md` | The pickup day, the admin page, the offline report, late people | "hazme el informe sin conexión", "who has not collected?", "how do I tick a pickup?", "organiza los turnos" | |
| `modes/troubleshooting.md` | Finds and repairs a failure | "no llega el código", "nobody can sign in", "the page is empty", "algo va mal" | |

## Scripts

None of them writes in the database or publishes anything.

| Script | Use |
|---|---|
| `scripts/status.py` | Health check of the files, the database, the access rules and the live site |
| `scripts/ikea_check.py` | Price, stock per store and delivery of the catalogue, or of a new product by its URL |
| `scripts/product_photo.py` | Saves the photo of a product, in the format of the others |
| `scripts/cart_list.py` | The final shopping list of the paid orders, with IKEA's money and the students' money kept apart |
| `scripts/cycle_check.py` | The gates of closing a cycle and opening the next one |
| `scripts/ikea_cart.js` | Runs in the IKEA cart page: adds, reads, corrects and checks |

Beside them: `python check_catalog.py` (the catalogue has no error), `python reports/build_orders_report.py` (the offline report), `start-server.bat` (the page on this computer).

## Prove it, every time

NOTHING IS TRUE HERE UNTIL YOU HAVE SEEN IT. This rule has no exception for small changes, for hurry, or for something that worked last time.

1. LOOK FIRST. Read the real state before you act: the row, the live page, the page of IKEA. A document, this skill and your memory say how it was, not how it is.
2. ACT ON ONE THING.
3. LOOK AGAIN, where the result is used and by another way than the one you used to act. A command that ends without an error proves nothing.
4. COMPARE what you see with what you expected, with numbers. If they differ, stop and find out why. Do not repeat the action "just in case".
5. SHOW THE EVIDENCE to the person: the row, the figure or the screenshot.

| You did | The proof |
|---|---|
| Changed a row | Read it again with a `select`, and look at the page that shows it |
| Published | `status.py`, last block, and the live page open in a browser |
| Added or changed a product | `check_catalog.py`, `status.py`, and its card in both languages |
| Marked payments | Rows changed = transfers in the list, and the sum of both |
| Moved the deadline | `status.py` and the countdown of the page |
| Changed an access rule | `status.py`, block ACCESS, and the test as a student of `modes/architecture.md` |
| Closed or opened a cycle | Every gate of its mode |
| Filled the cart | `CHECK` says EVERYTHING AGREES, after a reload |
| Changed the page or a script | Do in a browser what the student does; run the script and its self-check |
| Helped to decide | Every figure says where it comes from, and the decision is written where it acts |
| Repaired a failure | Make it fail first, then see the same steps work |

Say "I checked it" only for what you saw in this session, and say how. For the rest, write "NOT CHECKED" and why.
If a check cannot be done, because a login or a phone is missing, the task is NOT finished: tell the person exactly what they have to look at.
Never invent a price, a date, a name or a total to fill a gap.

## Rules that are never broken

- SECRET KEYS NEVER LEAVE THE DASHBOARD. `sb_secret_...` and `service_role` bypass every protection. Never write one in a file, a chat or a command. The `sb_publishable_...` key in the two HTML files is public by design.
- NEVER TYPE A PASSWORD, A CODE OR A TOKEN FOR SOMEONE. Open the page and let them sign in.
- PERSONAL DATA STAYS PRIVATE: emails, phones, rooms, payments, and the offline report. Never put any of it in `deploy/`, which anyone can download, nor in a message to the students.
- THE CODE REPOSITORY IS PUBLIC. Before each commit, read `git diff --staged`: no name, email, phone, room or payment of a real person, no export, no report and no secret. What is pushed once stays readable for ever, even after you delete it.
- A STUDENT CAN READ THEIR OWN `Observations` through the API. Write nothing there about another person.
- ONLY PAID ORDERS ARE BOUGHT, so the shopping list comes from `cart_list.py` or `purchase_cart`, and from no other place.
- TWO AMOUNTS THAT ARE NEVER MIXED: what the BDI pays IKEA, at IKEA's prices, and what the students pay the BDI, at rounded prices plus the fee. Always say which one a figure is.
- NEVER GO PAST THE IKEA CART. Paying is done by a person, with the Treasurer beside them.
- NEVER TICK `order_confirmed` FOR A STUDENT while the site is open. It is their own "my order is final".
- LOOK BEFORE YOU WRITE. Show the rows that a statement will change, then change them, then read them again.

ASK FOR A CLEAR YES before you: delete or empty anything, run the reset, move the closing date, change a price once orders exist, change an access rule, or send a message in someone's name. Say what will change, for how many people, and whether it can be undone. If the person already asked for exactly that, do not ask twice.

## When you finish

1. Prove the result, with the table above.
2. Run `status.py` again after any change to `deploy/`, to the products, to the settings or to an access rule.
3. Write what changed in the project's changelog, `IKEA X BDI WEB PAGE - CHANGELOG.md`, if the folder has it.
4. Commit and push, by file name and never with `git add -A`: `modes/setup.md`, "The code". Then look at the file on GitHub. Pushing does NOT publish the site: that is `netlify.md`.
5. Tell the person what you did, what you checked and what you could not check.

## Keep this skill true

This skill is part of the project, and a wrong instruction here is worse than none.
In the same change that alters one of these, correct the file that describes it:

- a table, a column, a view, a function, a grant or a policy: `modes/architecture.md`;
- a constant of `index.html` or `admin.html`, or the shape of `catalog.json`: `architecture.md`, and `close-and-open-cycle.md` or `catalogue.md`;
- a command, a screen or a limit of Supabase or Netlify: `supabase.md`, `netlify.md` or `setup.md`;
- a rule of the operation, such as the fee, the refunds or the payment proof: the mode of that task;
- a failure that took time to understand: a row in `troubleshooting.md`.

Write the rule as it is now, without its history: history goes to the changelog.
Lines marked NOT TESTED are honest gaps. Remove the mark only after you have done it and seen it work.
A new task gets a row in the routing table and, if it needs more than a few lines, its own file in `modes/`.
Keep this file short: the detail goes in the modes.
The notes in the folder above `<CODE>` that tell how the September 2026 cycle went are a record. Read them, and change one only when its author asks for exactly that.
