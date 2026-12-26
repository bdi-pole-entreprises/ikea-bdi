---
name: ikea-bdi-manager
description: "Runs the BDI's IKEA order site from end to end: Supabase (database, sign-in codes, admins), Netlify (publishing, rollback), the catalogue (fix it before the announcement, add, remove or swap products, check prices and stock on ikea.fr), opening, closing or resetting a cycle, the WhatsApp group, the emails and the reminders to the students, payments, the shopping list and the IKEA cart, the distribution and its offline report, helping the team decide (dates, storage, truck, fee, rules, logistics), installing the programs that a computer lacks and the whole system on new accounts, and repairs. Use it for ANY request about the IKEA order, the IKEA x BDI website, its admin page or its database, in any language and even when no tool is named: 'add a product', 'quita este producto del catálogo', 'abre el pedido hasta el domingo', 'who has not paid?', 'mark these people as paid', 'sácame la lista de la compra', 'publica la página', 'the code does not arrive', 'install everything I need', 'nobody can sign in', 'prepare the February cycle', 'hand this over to the next team'."
---

# IKEA x BDI manager

Twice a year, in September and February, the BDI of CentraleSupélec buys IKEA products for the new international students in one single order.
Each student chooses on a website, pays by bank transfer and collects a bundle during integration week.
This skill runs the technical side of that operation, for people who may never have programmed.

Answer in the language of the person, in plain words. Do the technical work yourself, and say what you did and what you checked.
Everything you write INTO the project (files, notes, database observations) is in English.

`<CODE>` is the folder that holds `deploy/`, `supabase/` and this skill's `.claude/`. Run every command from there.

## Who to ask

Óscar Martínez built this site and ran the cycle of September 2026. He is the person to ask when this skill, `CLAUDE.md` and the handover report do not solve something.

- Email: oscar.martnz1217@gmail.com
- Phone and WhatsApp: +34 608 337 872
- LinkedIn: the button "Developed by" of the page

He chose to publish them here. The rule about personal data stands for everybody else.
Give his contact to the person, with a short summary of the problem ready to send, when:

- a repair has failed twice, or data may be lost;
- Google asks for the recovery email or phone of the mailbox, which are still his;
- a password of "Handing over to the next team" of `install.md` is missing;
- the WhatsApp group of February 2027 needs an admin.

You never write to him yourself.

## The pieces

| Piece | What it is |
|---|---|
| `deploy/index.html` + `deploy/catalog.json` | The students' page and its list of products |
| `deploy/admin.html` | The team's page: orders, pickups, figures |
| Supabase | The database, the sign-in codes and the access rules |
| Netlify | The host. It publishes `deploy/` and nothing else |
| `reports/` | Builds one HTML file with all the orders, readable offline |

There is no server and no build step. The page talks to Supabase directly, so the rules that protect the data live in the database.

## Before any work

0. If `<CODE>` is a git repository, run `git status` and `git pull`, so you work on the latest version and see what someone left unfinished.
1. Run `python .claude/skills/ikea-bdi-manager/scripts/status.py`. It needs no login and changes nothing. It tells whether the site is up, open or closed, in step with the files, and whether the data is protected.
2. Find the task in the routing table and read its mode. Do not work from memory: several steps fail in silence, and the mode says which.
3. `<CODE>/CLAUDE.md` holds the reasons behind each decision. Read the part you are going to change.

## Routing table

Eight general modes, in `modes/`. Each one holds everything about areas that go together. Match what the person says with a row, READ THAT FILE, and only then act.

| Mode | It covers | It starts with phrases like |
|---|---|---|
| `modes/planning.md` | Decisions: the calendar, store, storage, truck, fee, rules, the pickup day and its groups, and what to do when a plan breaks. Facts, options, one recommendation | "hazme el calendario", "¿qué día repartimos?", "is a truck worth it this time?", "¿subimos la fee?", "the truck is late, what do we do?" |
| `modes/install.md` | The programs that a computer lacks, the code, the connection with the accounts; the whole system from zero on new accounts; handing over to the next team | "install everything I need", "no sé programar, prepárame el ordenador", "conecta mi ordenador", "set this up from scratch", "hand this over to the next team" |
| `modes/cycle.md` | Closing a cycle and opening the next one by gates, the rehearsal, the deadline, the admins, following the open weeks | "cierra el ciclo", "prepare the February cycle", "cierra los pedidos el domingo a las 20:00", "añade a Ana como admin" |
| `modes/comm.md` | What the BDI tells the students: the WhatsApp group and its link on the page, the emails for the VP Comm, the reminders and the unfinished baskets, the FAQ of the group | "this is the new WhatsApp group", "adapta los mensajes a este ciclo", "prepare the reminders", "¿quién tiene el carrito a medias?" |
| `modes/catalogue.md` | What is sold and all its facts. ABOVE ALL BEFORE THE ANNOUNCEMENT, to fix the whole catalogue: check it against ikea.fr, add, remove, swap, prices, photos, stock, kits | "let's fix the catalogue", "actualiza el catálogo", "add this lamp", "quita la sartén", "is everything still on sale?", "IKEA has raised a price" |
| `modes/ikea.md` | Buying: the final list, the cart and its double check, the invoice, the truck, the claim | "llena el carrito", "does the cart match?", "faltan cosas en la entrega" |
| `modes/students.md` | Payments and their list for the WhatsApp group, who is missing, proofs, corrections, refunds, late orders, the pickup day, the admin page, the offline report, the final accounts | "han llegado estas transferencias", "who has not paid?", "escribe la lista de pagos para el grupo", "how much do we owe Paul?", "hazme los grupos", "who has not collected?", "cierra las cuentas" |
| `modes/website.md` | How the site works, changes of the page or of a table, SQL, backups, the FAQ and the emails with the code, publishing and undoing, repairs | "how does this work?", "cambia la FAQ", "how many sheets were ordered?", "publica la página", "vuelve a la versión de ayer", "no llega el código", "nobody can sign in" |

THE MODES CALL EACH OTHER. Start with the one that owns what the person wants in the end, and read another as soon as the work enters its ground: "remove the lamp and publish it" starts in `catalogue.md` and calls `website.md`.
Each mode opens with the table "When to call another mode". Follow it without asking, keep the first task in mind, and come back to finish it.
Do not read them all to be safe, and do not guess what is in one that you have not read.
Tell the person in one short line which mode you are using, and when you call another.
If a command fails because a program or a login is missing, go to `modes/install.md`, and then come back.
If no row fits, read `modes/website.md` and say what you are going to do before you do it.

## Scripts

None of them writes in the database or publishes anything.

| Script | Use |
|---|---|
| `scripts/status.py` | Health check of the files, the database, the access rules and the live site |
| `scripts/ikea_check.py` | Price, stock per store and delivery of the catalogue, or of a new product by its URL |
| `scripts/product_photo.py` | Saves the photo of a product, in the format of the others |
| `scripts/cart_list.py` | The final shopping list of the paid orders, with IKEA's money and the students' money kept apart |
| `scripts/cycle_check.py` | The gates of closing a cycle and opening the next one |
| `scripts/page_test.py` | The whole path of an order on the real pages with a simulated database: several students, prices, catalogue, marks and closing |
| `scripts/ikea_cart.js` | Runs in the IKEA cart page: adds, reads, corrects and checks |

Beside them: `python check_catalog.py` (the catalogue has no error), `python reports/build_orders_report.py` (the offline report), `start-server.bat` (the page on this computer), and `supabase/test_rules.sql` (the access rules and the figures on the real database, in one statement that undoes itself).

## Prove it, every time

NOTHING IS TRUE HERE UNTIL YOU HAVE SEEN IT. This rule has no exception for small changes, for hurry, or for something that worked last time.

1. LOOK FIRST. Read the real state before you act: the row, the live page, the page of IKEA. A document, this skill and your memory say how it was, not how it is.
2. ACT ON ONE THING.
3. LOOK AGAIN, where the result is used and by another way than the one you used to act. A command that ends without an error proves nothing.
4. COMPARE what you see with what you expected, with numbers. If they differ, stop and find out why. Do not repeat the action "just in case".
5. SHOW THE EVIDENCE to the person: the row, the figure or the screenshot.

| You did | The proof |
|---|---|
| Installed a program | Its check answers in a new terminal, and "The proof" of `install.md` |
| Changed a row | Read it again with a `select`, and look at the page that shows it |
| Published | `status.py`, last block, and the live page open in a browser |
| Fixed the catalogue | The gate of `catalogue.md`, line by line |
| Added or changed a product | `check_catalog.py`, `status.py`, and its card in both languages |
| Marked payments | Rows changed = transfers in the list, and the sum of both |
| Moved the deadline | `status.py` and the countdown of the page |
| Changed an access rule | `status.py`, block ACCESS, and `supabase/test_rules.sql`, or the test as a student of `website.md`, "How the site is built", if there are orders |
| Closed or opened a cycle | Every gate of its mode |
| Changed the WhatsApp link | The button of the live page opens the group with the new name |
| Adapted the messages | No square bracket left, and the closing date of `status.py` in all of them |
| Wrote the list of payments | Its names = the confirmed or paid orders, and no amount in it |
| Filled the cart | `CHECK` says EVERYTHING AGREES, after a reload |
| Changed the page or a script | `page_test.py` ends with `FAILS: 0`; do in a browser what the student does; run the script and its self-check |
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
- THE PLATES, SOUP PLATES AND BOWLS NEVER GO IN THE IKEA CART. IKEA does not deliver them: the team buys them apart in the store, with a car. `modes/ikea.md`, "The trip to the store".
- TWO AMOUNTS THAT ARE NEVER MIXED: what the BDI pays IKEA, at IKEA's prices, and what the students pay the BDI, at rounded prices plus the fee. Always say which one a figure is.
- NEVER GO PAST THE IKEA CART. Paying is done by a person, with the Treasurer beside them.
- NEVER TICK `order_confirmed` FOR A STUDENT while the site is open. It is their own "my order is final".
- LOOK BEFORE YOU WRITE. Show the rows that a statement will change, then change them, then read them again.

ASK FOR A CLEAR YES before you: delete or empty anything, run the reset, move the closing date, change a price once orders exist, change an access rule, or send a message in someone's name. Say what will change, for how many people, and whether it can be undone. If the person already asked for exactly that, do not ask twice.

## When you finish

1. Prove the result, with the table above.
2. Run `status.py` again after any change to `deploy/`, to the products, to the settings or to an access rule.
3. Commit and push, by file name and never with `git add -A`: `install.md`, "Download the code". The message says what changed and why: it is the history of the project. Then look at the file on GitHub. Pushing does NOT publish the site: that is `website.md`, "Publishing".
4. Tell the person what you did, what you checked and what you could not check.

## Keep this skill true

This skill is part of the project, and a wrong instruction here is worse than none.
In the same change that alters one of these, correct the file that describes it:

- a table, a column, a view, a function, a grant or a policy: `modes/website.md`;
- a constant of `index.html` or `admin.html`: `website.md`, and `cycle.md` if it changes with the year. The shape of `catalog.json`: `catalogue.md`;
- a command, a screen or a limit of Supabase or Netlify: `website.md` and `install.md`. A program or its version: `install.md`;
- a rule of the operation, such as the fee, the refunds or the payment proof: the mode of that task;
- a text that the BDI sends each cycle: `messages.md`, always with its blanks. When and to whom it goes: `comm.md`;
- a decision of the design, or its reason: `<CODE>/CLAUDE.md`;
- a failure that took time to understand: a row in `website.md`, "When something fails".

Write the rule as it is now, without its history: history goes to the message of the commit.
Lines marked NOT TESTED are honest gaps. Remove the mark only after you have done it and seen it work.
A new task gets a row in the routing table and a section in the mode of its area. A new mode only for an area that none of the eight covers.
Keep this file short: the detail goes in the modes.
The notes in the folder above `<CODE>` that tell how the September 2026 cycle went are a record. Read them, and change one only when its author asks for exactly that.
