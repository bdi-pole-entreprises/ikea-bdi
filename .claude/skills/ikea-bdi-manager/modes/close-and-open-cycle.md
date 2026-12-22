# Closing a cycle and opening the next one

There are two cycles a year, September and February, on the same site. This is the only procedure that deletes things, so it goes by GATES.
A gate is a command. If it prints `FAIL`, STOP: solve it and run the same gate again. Never go round one, and never say that a gate passed without its output in front of you.

| Gate | Command | It proves |
|---|---|---|
| 1 | `cycle_check.py before --label <label> --save before.json` | This cycle can be closed |
| 2 | The dry run of `reset_cycle.sql` | The reset would do what is expected |
| 3 | `cycle_check.py after --label <label> --saved before.json` | Every order arrived identical, and nothing else changed |
| 4 | `cycle_check.py open --saved before.json`, and `status.py` | The site is ready, and still closed |
| 5 | The rehearsal | A real person can order |
| 6 | `status.py`, and the page on a phone | It is open, with the right date |

The scripts are in `.claude/skills/ikea-bdi-manager/scripts/`. Without the CLI login, use `--sql`, paste it in the SQL Editor, save the result and pass it with `--file`.
Keep `before.json` in a temporary folder until gate 4 passes. It holds counts, and no personal data.

ON A NEW PROJECT, IN ITS FIRST CYCLE, there is nothing to close: start at "Part 2".

## Part 1. Close

1. Ask the person to confirm that the cycle is over: bundles collected, refunds paid, accounts settled with the Treasurer. NEVER in the middle of a cycle.
2. Choose the label of the cycle that ENDS, one that nobody used: `2026-27` is September 2026, so February 2027 can be `2026-27-S8`.
3. ADMINS FIRST. The reset deletes every account whose email is not in `admins`: `dates-and-deadline.md`, "The admins".
4. GATE 1. Read each `WARN` to the person: those are people who have not paid or not collected.
5. Freeze the report: `python reports/build_orders_report.py`, then rename `IKEA orders report.html` with the label. Open it and count the orders: the same number as gate 1. It is private.
6. Export the table `orders` to a private CSV, and count its rows too.
7. Edit the four values at the top of `supabase/reset_cycle.sql`: the label, the date, the cap, the fee.
   PUT A DATE IN THE PAST, for example yesterday. A future date would open the site to everybody before the rehearsal.
8. GATE 2, the dry run. The header of the file gives one line to add before the final `end $$;`. The answer is a red error that starts with `DRY RUN:`, and it undoes everything. It must say the number of orders of gate 1, and `0 left`.
9. Tell the person how many orders move and how many accounts are deleted. The accounts do not come back. Wait for a clear yes.
10. Take the line out and run the file ONCE.
11. GATE 3. If it fails, touch nothing else: the orders are in `orders_archive`, in the CSV and in the report.
12. Open the admin page: the closed cycle has its small tab, with the same number of orders.

## Part 2. Prepare, with the site closed

1. Catalogue and prices: `catalogue.md`.
2. The values of the cycle. In `deploy/index.html`:

| Name | Example |
|---|---|
| `hero_eyebrow`, three times | `Nouveaux internationaux 2026–27`, and its English |
| `PAY_REF_PREFIX` | `IKEA 202627`. A NEW ONE EACH CYCLE, such as `IKEA 202627S8`: it tells the transfers apart |
| `PAY_IBAN`, `PAY_BENEFICIARY` | Confirm both with the Treasurer, every time, by a channel you trust |
| `https://chat.whatsapp.com/...` | The invitation to the new group |
| `MAX_PER_PERSON`, `DELIVERY_FEE_RATE` | The same as in `settings` |

   In `deploy/catalog.json`: a new `version`, such as `feb-2027-v1`.
   In Supabase: `how_steps` and `faqs`, in both languages. Look for dates and rules of the old cycle. `{MAX}` and `{RATE}` fill themselves.
   There is NO date in `index.html`.

3. Publish: `netlify.md`.
4. GATE 4. Both commands without a `FAIL`. In a first cycle there is no `before.json`: run it without `--saved`, and compare the lines `READ` by eye.

## Part 3. Rehearse

Set a date one hour ahead. The site is open to everybody during that hour, so do not share the link yet.

- [ ] From a phone on mobile data, someone who has NEVER signed in receives the code, in Gmail and in Outlook.
- [ ] They fill in the profile, make a basket and confirm it.
- [ ] The payment screen has the right amount, IBAN, holder and reference. Read them aloud against the Treasurer's message.
- [ ] The admin page shows the order under `Current`.
- [ ] Mark it paid in Supabase: the student's page says so.
- [ ] `cart_list.py` gives exactly the products of that order.
- [ ] Set the date in the past and reload: closed, and the student cannot change anything.
- [ ] Delete the test order from `orders`, and the test account in `Authentication`, `Users`.
- [ ] GATE 4 again: 0 orders, closed.

One failed line stops the opening. Correct it and repeat the whole list, not only that line.

## Part 4. Open

1. Write the real closing date: `dates-and-deadline.md`, "The closing date". THIS OPENS THE SITE.
2. GATE 6. `status.py` says `OPEN` and the right Paris date. The page on a phone shows the same countdown.
3. Only now, the announcement.
4. Look at the first real order when it arrives, in the admin page: the profile is complete and the total is right.

## If something goes wrong

- The reset is ONE statement: if it stops with an error, nothing changed. Read the error, and do not run it by pieces.
- It says that the label is already archived: the label is wrong. Do not delete the archive to get past it.
- Orders of the old cycle are missing: they are in `orders_archive`. Moving them back is a job to plan with the person, not a quick fix.

Tested in December 2026 on a local copy of the database built from the migrations, with invented people: the four checks, the dry run and the reset. On the real project, the dry run and the move of the orders of September 2026.
