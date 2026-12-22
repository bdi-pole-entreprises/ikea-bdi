# Supabase: the database

Contents: three ways in, running SQL, migrations, sign-in emails, backups, pausing, API.

## Three ways in

| Way | For what | Needs |
|---|---|---|
| Table Editor, in the dashboard | One cell at a time: a price, a payment, an admin | A person signed in |
| SQL Editor, in the dashboard | Any SQL. The way that always works | A person signed in |
| The CLI, from this computer | SQL from a file, without touching the browser | `npx supabase login` once, by the person, in a real terminal |

The dashboard of the project is `https://supabase.com/dashboard/project/<ref>`, where `<ref>` is the first part of `SUPABASE_URL` in `deploy/index.html`.

All three act as the owner of the database, so the access rules do not stop a mistake.

## Running SQL with the CLI

```
npx supabase@2.109.1 db query --linked -f <file.sql>
```

- Put the SQL in a UTF-8 FILE, never in the command: the Windows shell breaks the accents and the euro sign.
- The version is fixed on purpose. A newer one renames `--linked` to `--remote`.
- It prints only the result of the LAST statement. Use one statement per file, and end an update with `returning`.
- "Access token not provided" means that the login expired. Ask the person to run `npx supabase login`.
- "Cannot find project ref" means that the folder is not linked: `npx supabase@2.109.1 link --project-ref <ref>`.

Keep these files out of the project: they hold emails. Use a temporary folder.

## Running SQL in the browser

Open `https://supabase.com/dashboard/project/<ref>/sql/new`, paste, press Run.

- With Claude in Chrome, a simulated paste does not work in that editor. Focus `.monaco-editor textarea` and call `document.execCommand('insertText', false, sql)`. Read the text back before you run it.
- A window "Potential issues detected" appears for any delete, or for an update without `where`. Read which statement it means, then choose "Run query".

`supabase/queries.sql` has the ready-made questions: shopping list, totals, one order per person, who has not paid, price differences.

## The safe shape of an update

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

## Migrations

`supabase/migrations/` is the only description of the database. Anything done by hand that must exist on a new project goes there too.

1. Create `<YYYYMMDDHHMMSS>_<what_it_does>.sql`, later than the last one.
2. Write it so that running it twice does no harm: `if not exists`, `on conflict do update`, an `update` with fixed values.
3. See what would run: `npx supabase@2.109.1 db push --linked --dry-run`.
4. Apply: `npx supabase@2.109.1 db push --linked`. Or paste it in the SQL Editor.

A migration pasted by hand is not in the push history, so the next `db push` runs it again. Point 2 makes that harmless.
Never edit a migration that has been applied. Write a new one.
Only ASCII in values that the CLI sends: it breaks emoji.

## Sign-in emails

In `Authentication`:

- SMTP: the mailbox that sends the codes. Without your own SMTP, Supabase writes only to the members of the project, at 2 emails per hour.
- TEMPLATES "Confirm signup" AND "Magic link": both must contain `{{ .Token }}`, because new and known students receive different ones. They are not in any file, so copy them somewhere before you change them.
- RATE LIMITS: with your own SMTP the default is 30 emails per hour. Raise it before the announcement. The mailbox has its own daily limit too.
- One person can ask for one code every 60 seconds. A code lasts one hour by default. Its length must be 6.

Test with an address that has NEVER signed in, in Gmail and in Outlook. Look in the spam folder.

## Backups

The free plan promises no backup. Before a reset, a bulk change or a handover, export:

- one table: Table Editor, the table, `Export`, CSV;
- everything: `npx supabase@2.109.1 db dump --linked --data-only -f <private folder>/data.sql`. It may ask for the database password and for Docker. NOT TESTED here.

An export holds personal data. Keep it private and delete it when it stops being useful.

## A paused project

A free project pauses after about a week with almost no use. Then the page shows its products but no closing date, and nobody can sign in.
Open the dashboard, press `Resume project` and wait some minutes. Nothing is lost. It can be resumed during one year after the pause; after that, only its data can be downloaded.
Open the dashboard some days before each cycle, and look at the site every day while the orders are open.

## API, when the browser and the CLI are not enough

Management API: `https://api.supabase.com/v1/projects/<ref>`, with a personal access token that the person creates and puts in the variable `SUPABASE_ACCESS_TOKEN`. Never ask them to paste it in the chat. Useful paths, from the official reference and NOT TESTED here:

- `GET` the project: its `status`, such as `ACTIVE_HEALTHY` or `INACTIVE`.
- `POST /restore`: wakes a paused project.
- `PATCH /config/auth`: SMTP, `mailer_otp_length`, `rate_limit_email_sent`. An SMTP set this way stays at 2 emails per hour until that limit is set.
- `POST /database/query`: runs SQL. The CLI uses it.

Data API: `https://<ref>.supabase.co/rest/v1/<table>?select=*`, with the public key in the header `apikey`. It shows what a stranger can see, and `status.py` uses it for that.
