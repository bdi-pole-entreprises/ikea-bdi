# The website and its database

Everything technical: how the site works, its database, how it is published and how it is repaired.
They go together: most changes touch the page AND a table, and end with a publication and a check.

In this file: "How the site is built", "Supabase", "Publishing", "When something fails".

## When to call another mode

| If | Read also |
|---|---|
| a product or a price is what changes | `catalogue.md`. It comes back here to publish |
| the change is the deadline, an admin, or something of the year | `cycle.md` |
| the WhatsApp group, an email or a reminder | `comm.md` |
| the failure is one student's order or payment | `students.md` |
| the accounts do not exist yet | `install.md` |


## How the site is built

### Files

`deploy/` is the only copy of the site, and exactly what gets published. Never keep a second copy.

- `index.html`: the whole page, CSS and JS included. French by default, English optional; texts in the object `I18N`.
- `catalog.json`: `version`, `categories`, `kits`, `products`.
- `admin.html`: the team's page. It holds no data: everything arrives after a sign-in.
- `images/`: product photos. `assets/`: logos and the hero photo.

Outside `deploy/`, never published: `supabase/` (migrations, `queries.sql`, `reset_cycle.sql`, `test_rules.sql`), `reports/`, `check_catalog.py`, `start-server.bat`, `.claude/`.

The only dependency is `supabase-js` v2, loaded from a CDN. Do not add a framework or a build step.

### Constants to know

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

### Tables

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

### Views, for reading only

| View | The question it answers |
|---|---|
| `purchase_cart` | What do we BUY? Paid orders only |
| `purchase_breakdown` | What did people ORDER? Every order, paid or not |
| `purchase_totals` | One row: people, units, money, margin |

### Functions

`is_admin()` compares the email of the signed-in person with `admins`.
`set_collected`, `set_cash_in_safe` and `set_item_issue` write the three marks. Each asks `is_admin()` again and takes `p_cycle`: empty for `orders`, a label for that cycle in the archive.

### Who can do what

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

### How an order moves

1. The student types an email and receives a code of 6 to 8 digits. A new account gets the "Confirm sign up" email, a known one the "Magic link or OTP" email.
2. They fill in five mandatory fields. Those identify the order, because any email address is accepted.
3. The basket saves itself, 0.8 seconds after each change.
4. They tick "I confirm my order". The page locks and shows the amount, the IBAN and the reference.
5. They pay in euros and send the bank's proof in private to the VP Rel'Ent.
6. The BDI sets `paid`. The student sees "Payment received".

The cap and the confirmation lock are only in the page. The closing date is enforced by the database.

### Traps

- NO CATALOGUE, NO SIGN-IN, on purpose. If `catalog.json` fails to load, the page blocks the sign-in. Otherwise it would drop every line of a saved basket and save it empty.
- EVERY UPDATE ON `orders` REWRITES `updated_at`, by the trigger `orders_touch`. That is right for one real edit. For a bulk correction, disable it first and enable it after, or the real dates are lost for good.
- A NEW COLUMN IN `orders` GOES INTO `orders_archive` TOO, in the same migration and at the end. The reset copies by position.
- A NEW VIEW OVER `orders` NEEDS ITS REVOKE from `anon` and `authenticated`.
- THE REPORT IS MADE FROM `admin.html`, through five strings that the script replaces. After editing `admin.html`, run `python reports/build_orders_report.py --selftest`. Never chain a filter after `select()` in that page: the report would come out empty.
- SQUARE CORNERS, LIGHT MODE ONLY, the IKEA blue and yellow: the two pages share one look.


## Supabase

### Three ways in

| Way | For what | Needs |
|---|---|---|
| Table Editor, in the dashboard | One cell at a time: a price, a payment, an admin | A person signed in |
| SQL Editor, in the dashboard | Any SQL. The way that always works | A person signed in |
| The CLI, from this computer | SQL from a file, without touching the browser | `npx supabase login` once, by the person, in a real terminal |

The dashboard of the project is `https://supabase.com/dashboard/project/<ref>`, where `<ref>` is the first part of `SUPABASE_URL` in `deploy/index.html`.

All three act as the owner of the database, so the access rules do not stop a mistake.

### Running SQL with the CLI

```
npx supabase@2.109.1 db query --linked -f <file.sql>
```

- Put the SQL in a UTF-8 FILE, never in the command: the Windows shell breaks the accents and the euro sign.
- The version is fixed on purpose. A newer one renames `--linked` to `--remote`.
- It prints only the result of the LAST statement. Use one statement per file, and end an update with `returning`.
- "Access token not provided" means that the login expired: `install.md`, "Connect the accounts".
- ONE COMMAND AT A TIME. Two at once stay waiting at "Initialising login role..." and never end.
- In `projects api-keys`, the secret keys come masked. Do not ask for them.
- "Cannot find project ref" means that the folder is not linked: `npx supabase@2.109.1 link --project-ref <ref>`.

Keep these files out of the project: they hold emails. Use a temporary folder.

### Running SQL in the browser

Open `https://supabase.com/dashboard/project/<ref>/sql/new`, paste, press Run.

- With Claude in Chrome, a simulated paste does not work in that editor. Focus `.monaco-editor textarea` and call `document.execCommand('insertText', false, sql)`. Read the text back before you run it.
- A window "Potential issues detected" appears for any delete, or for an update without `where`. Read which statement it means, then choose "Run query".

`supabase/queries.sql` has the ready-made questions: shopping list, totals, one order per person, who has not paid, price differences.

### The safe shape of an update

```sql
-- 1. look
select email, name, paid, items->>'total_charged' as total from public.orders where email = '...';
-- 2. change, matching the amount you saw
update public.orders set paid = true, payment_method = 'transfer'
 where email = '...' and (items->>'total_charged')::numeric = 42.00 and not paid
returning email, name, paid;
```

If it returns no row, something changed meanwhile: look again, do not loosen the condition.

For a change on many rows of `orders`, wrap it so that `updated_at` survives:

```sql
begin;
alter table public.orders disable trigger orders_touch;
-- the update
alter table public.orders enable trigger orders_touch;
commit;
```

### Migrations

`supabase/migrations/` is the only description of the database. Anything done by hand that must exist on a new project goes there too.

1. Create `<YYYYMMDDHHMMSS>_<what_it_does>.sql`, later than the last one.
2. Write it so that running it twice does no harm: `if not exists`, `on conflict do update`, an `update` with fixed values.
3. See what would run: `npx supabase@2.109.1 db push --linked --dry-run`.
4. Apply: `npx supabase@2.109.1 db push --linked`. Or paste it in the SQL Editor.

A migration pasted by hand is not in the push history, so the next `db push` runs it again. Point 2 makes that harmless.
Never edit a migration that has been applied. Write a new one.
Only ASCII in values that the CLI sends: it breaks emoji.

### Sign-in emails

In `Authentication`:

- SMTP: the mailbox that sends the codes. Without your own SMTP, Supabase writes only to the members of the project, at 2 emails per hour.
- TEMPLATES "Confirm sign up" AND "Magic link or OTP": both must contain `{{ .Token }}`, because new and known students receive different ones. Their body is `supabase/email_templates/sign_in_code.html`: change the file first, and paste it in both.
- RATE LIMITS: with your own SMTP the default is 30 emails per hour. Raise it before the announcement. The mailbox has its own daily limit too.
- By default one person can ask for one code every 60 seconds; the values that this site needs are in `install.md`, "Stage 4. The sign-in codes". A code lasts one hour. The page takes codes of 6 to 8 digits.
- WITHOUT A SAVED SMTP the templates and the limit of emails cannot be edited: the panel shows them locked.

Test with an address that has NEVER signed in, in Gmail and in Outlook. Look in the spam folder.

### Backups

The free plan promises no backup. Before a reset, a bulk change or a handover, export:

- one table: Table Editor, the table, `Export`, CSV;
- everything: with Docker Desktop running, `npx supabase@2.109.1 db dump --linked --data-only --use-copy -f <private folder>/data.sql`. The first time it downloads an image of 3 GB and takes about a minute. Without Docker it fails with `failed to connect to the docker API` and leaves an empty file, so open the file and look for its `COPY "public"` blocks. Without Docker, export each table as CSV, or put `select jsonb_agg(to_jsonb(t)) from public.<table> t;` in a file and run `npx supabase@2.109.1 db query --linked -o json -f <file>`.

TO RESTORE, tested on 24 December 2026 in an empty local database: the same rows, rules and permissions as the live one, and `test_rules.sql` right.

1. THE STRUCTURE COMES FROM THE MIGRATIONS, NEVER FROM A DUMP OF THE SCHEMA. Restoring that dump let a student change `collected_at`, `payment_method`, `issue_ids` and `Observations`, because Supabase adds its default permissions and the dump does not take them away.
2. Create a new project with "Grant API access to new tables automatically" ticked, and run `npx supabase@2.109.1 db push`. In a local database, `auto_expose_new_tables = true` in `config.toml` is that box.
3. Load only the `COPY "public"...` blocks of `data.sql`, in one transaction, after `SET session_replication_role = replica;` and a `TRUNCATE` of those tables, because the migrations already bring products and texts. If there are orders, the blocks `auth.users` and `auth.identities` come first. A restore with real orders is NOT TESTED.
4. Run `supabase/test_rules.sql`: no `FAIL`. It only runs while `orders` is empty.

An export holds personal data. Keep it private and delete it when it stops being useful.

### A paused project

A free project pauses after about a week with almost no use. Then the page shows its products but no closing date, and nobody can sign in.
Open the dashboard, press `Resume project` and wait some minutes. Nothing is lost. It can be resumed during one year after the pause; after that, only its data can be downloaded.
A few reads every day from somewhere outside normally prevent the pause, but Supabase does not guarantee it.
SUCH A TASK EXISTS SINCE 29 12 2026: see "The daily read that prevents the pause", below.
Open the dashboard some days before each cycle, and look at the site every day while the orders are open.

### The daily read that prevents the pause

A GitHub Action is a task that GitHub runs on its own computers at a set time, so it needs no computer of ours.
The one of this project is the workflow `keepalive` of a private repository `supabase-keepalive`, on the personal GitHub account of who built the site. Its only files are `.github/workflows/keepalive.yml` and a `README.md`.

- What it does: every day at 05:17 UTC it reads the column `id` of `settings` five times, in the project `rultcjiqnzhstodvzmfn`, with the publishable key. It writes nothing and holds no secret.
- Cost: nothing. A private repository of the free plan has 2000 minutes a month, and this uses about one a day.
- The repository stays private: GitHub switches off the scheduled tasks of a public one after 60 days without activity.
- Check it: tab `Actions` of the repository, or `gh run list -R <account>/supabase-keepalive`. A run by hand: `Run workflow` there, or `gh workflow run keepalive -R <account>/supabase-keepalive`.
- A failed run, or a warning of a pause sent by Supabase: open the dashboard of Supabase. A run can be late or be skipped.
- Stop it: disable the workflow or delete the repository.
- If the project or its publishable key changes, change `URL` and `KEY` in the workflow. The key is `SUPABASE_ANON` of `deploy/index.html`.
- To have one again after a handover: create a private repository with this file, run it once by hand and check that the log shows five answers. `gh` needs the permission `workflow` to push it (`gh auth refresh -s workflow`), or create the file on github.com.

```yaml
name: keepalive
on:
  schedule:
    - cron: '17 5 * * *'   # every day, 05:17 UTC
  workflow_dispatch:
permissions: {}
jobs:
  ping:
    runs-on: ubuntu-latest
    timeout-minutes: 5
    steps:
      - name: Read one row, five times
        env:
          URL: https://rultcjiqnzhstodvzmfn.supabase.co/rest/v1/settings?select=id
          # Publishable key: public by design, the website ships it
          KEY: sb_publishable_7Vp4trPrnxzknWNn-ZmYhQ_I3fvne1w
        run: |
          for i in 1 2 3 4 5; do
            curl -fsS --retry 3 --max-time 30 -H "apikey: $KEY" "$URL"
            echo
          done
```

### API, when the browser and the CLI are not enough

Management API: `https://api.supabase.com/v1/projects/<ref>`, with a personal access token that the person creates and puts in the variable `SUPABASE_ACCESS_TOKEN`. Never ask them to paste it in the chat. Useful paths, from the official reference and NOT TESTED here:

- `GET` the project: its `status`, such as `ACTIVE_HEALTHY` or `INACTIVE`.
- `POST /restore`: wakes a paused project.
- `PATCH /config/auth`: SMTP, `mailer_otp_length`, `rate_limit_email_sent`. An SMTP set this way stays at 2 emails per hour until that limit is set.
- `POST /database/query`: runs SQL. The CLI uses it.

Data API: `https://<ref>.supabase.co/rest/v1/<table>?select=*`, with the public key in the header `apikey`. It shows what a stranger can see, and `status.py` uses it for that.


## Publishing

Publish only after a change inside `deploy/`. A change in Supabase is live at once and needs no deploy.

### Before

1. `python check_catalog.py` must say OK. With a broken `catalog.json` the page shows no product and nobody can sign in.
2. If you changed `index.html` or `admin.html`: `python .claude/skills/ikea-bdi-manager/scripts/page_test.py`, which must end with `FAILS: 0`. If you changed `admin.html`, also `python reports/build_orders_report.py --selftest`.
3. Look at the page on this computer: `start-server.bat`, or `python -m http.server 8791` INSIDE `deploy/`, then http://127.0.0.1:8791/. Opening the file directly does not work, because the catalogue does not load. Stop the server afterwards.
4. `python .claude/skills/ikea-bdi-manager/scripts/status.py --offline` must say that `deploy/` holds only the files of the site.

`index.html`, `admin.html`, `catalog.json` and the photos travel together. A deploy replaces the whole site.

### Publish

BY HAND, the usual way: `https://app.netlify.com`, the project, and drag the folder `deploy/` onto the box `Drop files to deploy`, at the left. A window shows what is going to be published: press `Publish new version`, because NOTHING IS PUBLISHED UNTIL THEN. A zip works too if `index.html` is at its root. With Claude in Chrome, make the zip in a temporary folder and upload it there.

BY COMMAND, after the person has signed in once (`install.md`, "Connect the accounts"). FIRST `npx netlify-cli status`: the email has to be the one of the BDI, because a computer can keep a personal session, and that one does not see this site. `Your session has expired` or `Unauthorized` means signing in again: `logout`, then `login` in its own window. Publish by hand meanwhile.

```
npx netlify-cli deploy --prod --no-build --dir deploy --site <site name or id> --message "<what changed>"
```

Without `--prod` it makes a draft with its own address, which is a good rehearsal. Both tested on 22 December 2026, on a new project and on the real site: seconds each.

BY API, for an automation, with a personal token in a variable: `POST https://api.netlify.com/api/v1/sites/<site id>/deploys`, the zip as body and `Content-Type: application/zip`; then `GET /api/v1/deploys/<id>` until `state` is `ready`. From the official docs, NOT TESTED here.

### After

Run `status.py`. Its last block compares the live site with the files.
Netlify rewrites some lines by itself: `admin.html` becomes `/admin`, and it adds a comment and `meta` tags. The script already ignores them. Any other difference is an old copy.
Then open the live page: the products, the closing date, both languages.

### Undo

In `Deploys`, open the last good deploy and press `Publish deploy`. It is immediate, it costs nothing and it does not touch the database. By command, tested:

```
npx netlify-cli api listSiteDeploys --data "{\"site_id\":\"<site id>\"}"
npx netlify-cli api restoreSiteDeploy --data "{\"site_id\":\"<site id>\",\"deploy_id\":\"<deploy id>\"}"
```

Netlify deletes old deploys after 30 days on the free plan, so the folder on disk is the real copy.
Then correct the files in `deploy/`, or the next deploy brings the error back.

### Limits of the free plan

Read in the official pages in December 2026; check them before you count on them.

- 300 credits a month, and each production deploy costs 15: about 20 deploys a month. Drafts and undoing cost nothing. The credits belong to the account and not to one site, so a test site spends the same ones: rehearse with drafts. Netlify writes an email at 50 %. When the credits run out the site stops until the next month, so group your changes.
- One member only. The team shares the BDI's own account.

### The address

`Project configuration`, `Change project name`. The address changes at once and the old one answers 404 (seen in the test). So choose the name BEFORE sharing the link.
After a change, correct the `Site` link in `admin.html`, the messages in `reports/build_orders_report.py`, the emails to the students and any note with the link. Then deploy and run `status.py`.


## When something fails

Run `status.py` first. It separates the page, the database and the published copy.

| What happens | Look at |
|---|---|
| Products are there, no closing date, nobody can sign in | Supabase is paused: "A paused project" |
| No product at all, and an error in the grid | `catalog.json` is broken or missing: `python check_catalog.py`, correct, publish. To gain time, undo the deploy |
| The code does not arrive, to anybody, or the page says "Error sending confirmation email" | SMTP: the app password was revoked, which a change of the mailbox's password does by itself (paste a new one: `install.md`, stage 1), or the mailbox reached its daily limit. `Authentication`, `Logs` |
| The code does not arrive, only on the busy day | The emails per hour in `Rate Limits` |
| The code does not arrive, to one person | Spam, a typing error in the address, or two requests in less than 60 seconds |
| The email arrives with a link and no code | `{{ .Token }}` is missing in ONE of the two templates |
| "Token has expired or is invalid" | An old code. Only the last one works, for one hour |
| The site is closed and should be open, or the reverse | `settings.deadline`, read in Paris time |
| The countdown is wrong on one computer | The clock of that computer |
| An admin sees "not authorised" | Their email in `admins`: another address, or a typing error |
| An admin sees no orders | The tab of the cycle. After the reset, `Current` is hidden until the first order |
| A price is not the one of the JSON | It is not an error: the table wins. `catalogue.md`, "Prices" |
| A product is not on the page | `active` in the table, or its block in the JSON |
| A student cannot edit | They confirmed the order, or the site is closed |
| A basket lost a product | It was hidden or removed from the catalogue |
| "permission denied" when a student saves | A grant is missing on a column of `orders`. Compare with the migrations; never open the whole table |
| Orders of other people are visible | CLOSE FIRST, think after: see below |
| "Not saved" in the admin page | The session ended: sign in again. Or the function refused: look at `admins` |
| The page did not change after publishing | The deploy went to another site, or was a draft: the last block of `status.py` |
| "Site not available" on Netlify | The credits of the month ran out: "Publishing" |
| "Access token not provided" | The login expired: `install.md`, "Connect the accounts" |
| "Cannot prompt for input" or "Cannot use automatic login flow" | The login ran inside the assistant. Open a real window: the same section |
| A command stays at "Initialising login role..." | Two were running at once. Stop them and run one |
| Something covers the basket, "Powered by Netlify" | The badge of Netlify, which the free plan cannot hide: `install.md`, "Stage 6. Netlify" |
| The page asks for a Netlify login | The project is private: `install.md`, "Stage 6. Netlify" |
| Broken accents after a CLI run | The SQL was in the command and not in a UTF-8 file |
| The report stops and names an anchor | `admin.html` changed one of its five strings: `reports/ORDERS REPORT GENERATOR.md` |
| `ikea_check.py` has no stock for anything | IKEA changed its public client id. The script says where to find it |
| The page works on the computer and shows an old copy | Another local server is still alive on port 8791: `netstat -ano`, then stop that process |

### If personal data is exposed

1. Close the door. For a table: `revoke select on public.<table> from anon, authenticated;`. For a file: take it out of `deploy/` and publish again, then delete the old deploy in Netlify, because it keeps its own address.
2. If a secret key leaked, create a new one and disable the old one in the dashboard, `Project Settings`, `API Keys`.
3. Check from outside with `status.py`.
4. Tell the person in charge: what, since when, how many people. In the EU, a leak of personal data can have to be reported within 72 hours. That decision is not yours: say it and let them ask the school.
5. Restore the access little by little, with the check of "How the site is built".

### If you do not find the cause

Reproduce it as the person did: same page, a private window, a phone. Read the console of the browser and `Logs` in Supabase. Change one thing at a time.
If the orders are open and it takes long, undo the last deploy, tell the group that nothing is lost, and move the closing date if needed.
