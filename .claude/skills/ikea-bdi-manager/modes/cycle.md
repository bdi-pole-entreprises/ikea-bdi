# Installing, opening, running and closing a cycle

The life of a cycle: the accounts and the computer, closing the old cycle, opening the new one, its WhatsApp group and its messages, its deadline and its admins.
On new accounts, start at "Installing from zero" and go on to "Closing and opening", Part 2. On accounts that work, start at "Closing and opening".

In this file: "Installing from zero", "Closing and opening", "The WhatsApp group and the messages", "The deadline and the admins".

## When to call another mode

| If | Read also |
|---|---|
| a date is not chosen yet | `planning.md`. Never invent it to go on |
| the catalogue of the year has to be fixed, always before the announcement | `catalogue.md` |
| something has to be published, or a command of Supabase fails | `website.md` |
| a payment or a refund of the cycle that ends is still open | `students.md`, before you close |


## Installing from zero

For a new team, a new account or a lost project. Do it with days to spare, never in the week of the announcement.
The accounts belong to the BDI and not to a person. Nothing is transferred from a personal account.

The person creates each account, accepts its terms and types every password. You guide, and you do the rest.

### 1. The computer

| Program | For | Check |
|---|---|---|
| Python 3.11 or later | The checks, the local page, the report | `python --version` |
| Git | Downloading the code and saving each change | `git --version` |
| Node.js 20 or later | `npx`, which runs the Supabase and Netlify tools | `node --version` |
| Google Chrome | The dashboards, and the report's own test | |
| Claude in Chrome | Filling the IKEA cart | The extension is connected |
| Pillow, only for new photos | `product_photo.py` | `python -m pip install pillow` |

The rest of the scripts use only what Python brings.

#### Signing in to the tools

The person signs in once for each tool, in a REAL terminal window and not through `!` nor through your own shell. The tools notice an assistant and refuse to ask anything. Open the window for them:

```
powershell -NoProfile -Command "Start-Process cmd -ArgumentList '/k','npx --yes supabase@2.109.1 login --agent no'"
powershell -NoProfile -Command "Start-Process cmd -ArgumentList '/k','npx --yes netlify-cli login'"
```

They press Enter, sign in with the BDI's account in the browser and, for Supabase, copy the code back into the window. Nobody pastes a code or a token in the chat.
The proof: `npx supabase@2.109.1 projects list` and `npx netlify-cli status`.

#### The code

It is at https://github.com/osmaza17/ikea-bdi, and anyone can read it. Only the people its owner invites can change it.

```
git clone https://github.com/osmaza17/ikea-bdi.git
```

A new team that wants its own copy presses `Fork` on that page, with the BDI's GitHub account, and clones the fork. Everything comes with it, this skill included.
To write in the original instead, its owner adds them in `Settings`, `Collaborators`.

To save a change:

```
git pull
git add <file> <file>
git diff --staged
git commit -m "<what changed>"
git push
```

`.gitignore` keeps exports and reports out, and it is only a net: `git diff --staged` is the check, because the repository is public.
The repository and the site are two different things. A push does not publish, and a publication does not push.

### 2. The mailbox

A mailbox of the BDI, with two-step verification on. In Gmail, create an app password at https://myaccount.google.com/apppasswords.
It is shown once. The person keeps it in the BDI's password manager and pastes it in Supabase in step 5.

### 3. The Supabase project

Create the account at https://supabase.com with that mailbox, then `New project`, in a region of western Europe.
Keep the database password in the password manager.
`<ref>` is the code in the address of the dashboard.

### 4. The database

```
npx supabase@2.109.1 login
npx supabase@2.109.1 link --project-ref <ref>
npx supabase@2.109.1 db push --linked --dry-run
npx supabase@2.109.1 db push --linked
```

The person runs `login`, in the window that "Signing in to the tools" explains. `link` replaces the old project of this folder.
`link` and `db push` may ask for the database password. The person puts it in the variable `SUPABASE_DB_PASSWORD` of their terminal, never in the chat.
The push creates the tables, the rules, the products, the prices, the steps and the FAQ, in a few seconds. The many `NOTICE ... does not exist, skipping` are normal.

Tested on 22 December 2026 on a new, empty project of the free plan: every migration applied, 51 products, 13 questions of the FAQ, 5 steps, and the site CLOSED, because the date that the files bring is in the past.
If a migration fails, read which one and correct the cause with a new project, because nothing is lost yet. Do not switch off a rule to get past it.
The project can also be created by command: `npx supabase@2.109.1 projects create "<name>" --org-id <id> --region eu-west-3`, with the id that `orgs list` gives. The free plan allows two active projects.

Then, in the SQL Editor:

```sql
-- the migrations bring an invented address as a placeholder
delete from public.admins;
insert into public.admins (email) values ('<first admin>'), ('<second admin>');
-- closed until the rehearsal is done; the date is Paris time
update public.settings
   set deadline = timestamp '2027-01-01 20:00' at time zone 'Europe/Paris',
       max_per_person = 300, delivery_fee_rate = 0.05;
select * from public.admins;
```

### 5. The sign-in codes

In `Authentication`, IN THIS ORDER, because the templates and the limit of emails stay locked until the SMTP is saved:

1. `Emails`, `SMTP Settings`: on. Sender and user: the BDI mailbox. For Gmail, host `smtp.gmail.com`, port 465. The person pastes the app password. A yellow notice says that Gmail is for personal mail: it is expected, and the September 2026 cycle ran that way.
2. `Emails`, `Templates`, "Confirm sign up" AND "Magic link or OTP": subject `Ton code BDI x IKEA`, and as body the whole file `supabase/email_templates/sign_in_code.html`, the same in both. It carries `{{ .Token }}`, which is where the code goes. That file was looked at in a browser, and NOT TESTED through a real mailbox.
3. `Rate Limits`. The SMTP alone gives 30 emails per hour, and the students of one residence can share one IP address. The values of September 2026:

| Limit | Value |
|---|---|
| Sending emails | 300 per hour |
| Sign-ins and token refreshes | 300 per 5 minutes |
| Token verifications | 300 per 5 minutes |
| Sign-ups and sign-ins (OTP, magic link) | 300 per 5 minutes |
| Minimum interval per user | 5 seconds |

4. The length of the code needs nothing. A new project sends 8 digits, and the page takes from 6 to 8. It is in `Sign In / Providers`, `Email`, `Email OTP length`. With 8 the page checks the code by itself; with fewer, the student presses the button.

Without the SMTP, Supabase writes only to the members of the project and refuses the rest, so a test with a real student address needs it.

### 6. The page

In the dashboard, copy the project URL and the PUBLISHABLE key. Paste them in `SUPABASE_URL` and `SUPABASE_ANON`, in `deploy/index.html` AND in `deploy/admin.html`.
Then change the values of the cycle: "Part 2. Prepare, with the site closed".

Run `python check_catalog.py` and `status.py`. The block ACCESS must be all OK before anybody receives the link.

### 7. Netlify

Create the account with the same mailbox. Drag `deploy/` onto the page. Change the name of the project BEFORE sharing the link.
TURN OFF THE BADGE: a new free project shows "Powered by Netlify" over the basket of the page. `Project configuration`, `General`, `Powered by Netlify badge`. Then reload the page and see that it is gone.
By command: `npx netlify-cli sites:create --name <name> --disable-linking`, and then "Publishing" of `website.md`.
Put the new address in the `Site` link of `admin.html` and in the messages of `reports/build_orders_report.py`, and publish again: `website.md`, "Publishing".

### 8. The rehearsal

"Part 3. Rehearse". The site is not ready until a code has reached an address that had never signed in.

### Handing over to the next team

- Give them the accounts through the password manager, never through a chat. They change the passwords and the recovery phone.
- Add their emails to `admins`, let them sign in, and only then delete those who leave.
- Give them the address of the repository, https://github.com/osmaza17/ikea-bdi. This skill travels inside it. The reports and the exports of each cycle are not there, because they are private: hand them over apart.
- Revoke the access tokens of the computers that stop working on it: Supabase `Account`, `Access Tokens`; Netlify `User settings`, `Applications`.
- Tell them what is personal data and where the archive of each cycle is.
- The bank is the Treasurer's. The account that the page shows is the one of the BDI, the same every year.


## Closing and opening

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

### Part 1. Close

1. Ask the person to confirm that the cycle is over: bundles collected, refunds paid, accounts settled with the Treasurer. NEVER in the middle of a cycle.
2. Choose the label of the cycle that ENDS, one that nobody used: `2026-27` is September 2026, so February 2027 can be `2026-27-S8`.
3. ADMINS FIRST. The reset deletes every account whose email is not in `admins`: "The admins".
4. GATE 1. Read each `WARN` to the person: those are people who have not paid or not collected.
5. Freeze the report: `python reports/build_orders_report.py`, then rename `IKEA orders report.html` with the label. Open it and count the orders: the same number as gate 1. It is private.
6. Export the table `orders` to a private CSV, and count its rows too.
7. Edit the four values at the top of `supabase/reset_cycle.sql`: the label, the date, the cap, the fee.
   PUT A DATE IN THE PAST, for example yesterday. A future date would open the site to everybody before the rehearsal.
8. GATE 2, the dry run. The header of the file gives one line to add before the final `end $$;`. That text is also inside the header itself: add the line before the LAST one of the file, or the SQL breaks. The answer is a red error that starts with `DRY RUN:`, and it undoes everything. It must say the number of orders of gate 1, and `0 left`.
9. Tell the person how many orders move and how many accounts are deleted. The accounts do not come back. Wait for a clear yes.
10. Take the line out and run the file ONCE.
11. GATE 3. If it fails, touch nothing else: the orders are in `orders_archive`, in the CSV and in the report.
12. Open the admin page: the closed cycle has its small tab, with the same number of orders.

### Part 2. Prepare, with the site closed

1. THE WHOLE CATALOGUE, fixed: `catalogue.md`, "Fixing the catalogue before the announcement", up to its gate. Without it there is no rehearsal and no announcement.
2. The values of the cycle. In `deploy/index.html`:

| Name | Example |
|---|---|
| `hero_eyebrow`, three times | `Nouveaux internationaux 2026–27`, and its English |
| `PAY_REF_PREFIX` | `IKEA 202627`. A NEW ONE EACH CYCLE, such as `IKEA 202627S8`: it tells the transfers apart |
| `PAY_IBAN`, `PAY_BENEFICIARY` | NOTHING TO CHANGE: the account of the BDI is the same every year. If someone asks you to change it, the Treasurer confirms it first, in person |
| `https://chat.whatsapp.com/PUT_THE_NEW_GROUP_HERE` | The invitation to the new group, which the team creates: "The WhatsApp group and the messages". Gate 4 fails while the placeholder is there |
| `MAX_PER_PERSON`, `DELIVERY_FEE_RATE` | The same as in `settings` |

   In `deploy/catalog.json`: a new `version`, such as `feb-2027-v1`.
   In Supabase: `how_steps` and `faqs`, in both languages. Look for dates and rules of the old cycle. `{MAX}` and `{RATE}` fill themselves.
   There is NO date in `index.html`.

3. Publish: `website.md`, "Publishing".
4. GATE 4. Both commands without a `FAIL`. In a first cycle there is no `before.json`: run it without `--saved`, and compare the lines `READ` by eye.

### Part 3. Rehearse

Set a date one hour ahead. The site is open to everybody during that hour, so do not share the link yet.

- [ ] From a phone on mobile data, someone who has NEVER signed in receives the code, in Gmail and in Outlook.
- [ ] They fill in the profile, make a basket and confirm it.
- [ ] The payment screen has the right amount, IBAN, holder and reference. Read them aloud.
- [ ] The admin page shows the order under `Current`.
- [ ] Mark it paid in Supabase: the student's page says so.
- [ ] `cart_list.py` gives exactly the products of that order.
- [ ] Set the date in the past and reload: closed, and the student cannot change anything.
- [ ] Delete the test order from `orders`, and the test account in `Authentication`, `Users`.
- [ ] GATE 4 again: 0 orders, closed.

One failed line stops the opening. Correct it and repeat the whole list, not only that line.

### Part 4. Open

1. Write the real closing date: "The closing date". THIS OPENS THE SITE.
2. GATE 6. `status.py` says `OPEN` and the right Paris date. The page on a phone shows the same countdown.
3. Only now, the announcement, with the messages of "The WhatsApp group and the messages".
4. Look at the first real order when it arrives, in the admin page: the profile is complete and the total is right.

### If something goes wrong

- The reset is ONE statement: if it stops with an error, nothing changed. Read the error, and do not run it by pieces.
- It says that the label is already archived: the label is wrong. Do not delete the archive to get past it.
- Orders of the old cycle are missing: they are in `orders_archive`. Moving them back is a job to plan with the person, not a quick fix.

Tested on 22 December 2026 on a new Supabase project with invented people, from the first migration to gate 4: the checks, the dry run and the reset, and every archived order came out identical. On the real project, the dry run and the move of the orders of September 2026.


## The WhatsApp group and the messages

Each cycle has its own group, so that nobody reads the dates of the previous one. A PERSON OF THE TEAM CREATES IT. You do the rest: the link on the page, and the messages for the VP Comm.
The group comes before "Part 2. Prepare", and the messages before the announcement.

### The group and its link

1. Ask the person to create the group, with the cycle in its name, and to give you its invitation link: `Invite via link` in the information of the group.
   The page is public, so anybody can read that link. Ask them to turn on the approval of new members, in the permissions of the group.
2. Cut whatever comes after a `?` in the link. It must have the form `https://chat.whatsapp.com/<code>`.
3. Put it in `deploy/index.html`, in the place of the old one or of `PUT_THE_NEW_GROUP_HERE`. It is there ONCE, and it serves both languages.
4. Publish: `website.md`, "Publishing".
5. PROVE IT on the live page, in French and in English: the button opens WhatsApp with the NAME of the new group. The name is the proof, because an old link opens too. Do not join.
6. Ask the person to revoke the link of the group of the last cycle, with `Reset link`: the old one can still be read in the history of the repository.

NOT TESTED with a real group.

### The messages for the VP Comm

The models are in `messages.md`, beside `SKILL.md`: the first email, the reminder, the last call, the unfinished baskets, the email to the DPIET, the short reminder and the FAQ of the group.

1. READ THE FACTS, and do not remember them: the closing date and the cap from `settings`, the address of the live page, the link of the group from `deploy/index.html`. The day of the distribution, the room, the truck, and the name and phone of the VP Rel'Ent come from the person. Ask for all that is missing in one question.
2. Write the messages with those facts. Check each weekday with a real calendar. Keep what the models say about the payment in euros, the proof in private, the fees of the bank and the pickup on campus: each line answers a mistake of an earlier cycle.
3. Save them in a file OUTSIDE `<CODE>`, because they carry a name and a phone and the repository is public.
4. PROVE IT: no square bracket is left except the marker `[IKEA]`, no date is of another cycle, and the closing date is the same in every message and in `status.py`. Open the two links from the text of the first email.
5. Give them to the person with a line for each one: the day it goes out and who sends it. The emails go in blind copy. YOU SEND NOTHING.

If the closing date moves, write the messages again and tell the person which ones have already gone out with the old date.


## The deadline and the admins

### The closing date

It lives in ONE place: `settings.deadline`. The page opens and closes by itself with it, and the database refuses any change after it. No deploy is needed.

Always write it as Paris time, and let the database do the conversion:

```sql
update public.settings
   set deadline = timestamp '2027-01-24 20:00' at time zone 'Europe/Paris'
returning deadline at time zone 'Europe/Paris' as paris_time;
```

The Table Editor shows it in UTC: one hour less in winter, two in summer.

- A date in the FUTURE opens the site for EVERYBODY at once.
- A date in the PAST closes it at once. A page that is already open closes when it is reloaded, or when its countdown ends.
- The clock of the student's computer changes only what they see. The database decides.

LETTING ONE LATE PERSON IN: write a date some hours ahead, wait until they confirm, and put the old date back the same day. Meanwhile anybody can order. Do it only while the IKEA order is not placed. Then follow "After a late order" in `students.md`, "Orders and payments".

After writing it, prove it: run `status.py`, which reads the date from outside, and reload the page.

### The admins

```sql
insert into public.admins (email) values ('...') on conflict do nothing;
delete from public.admins where email = '...';
```

It works at once. An admin sees the email, the phone and the room of every student: tell them.

### While the orders are open

Look at the site once a day. The day of the announcement, look at the sign-in emails too: `Authentication`, `Logs`.
How it goes: `select * from public.purchase_totals;`.
Who has a basket but has not confirmed, for the reminder:

```sql
select email, name, (items->>'total_charged')::numeric as total from public.orders
 where not order_confirmed and jsonb_typeof(items->'articles') = 'array'
   and jsonb_array_length(items->'articles') > 0 order by updated_at desc;
```

Emails to many students go in blind copy.
