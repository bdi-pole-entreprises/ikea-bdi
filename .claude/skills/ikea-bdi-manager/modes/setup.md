# From zero: accounts, computer, database, site

For a new team, a new account or a lost project. Do it with days to spare, never in the week of the announcement.
The accounts belong to the BDI and not to a person. Nothing is transferred from a personal account.

The person creates each account, accepts its terms and types every password. You guide, and you do the rest.

## 1. The computer

| Program | For | Check |
|---|---|---|
| Python 3.11 or later | The checks, the local page, the report | `python --version` |
| Git | Downloading the code and saving each change | `git --version` |
| Node.js 20 or later | `npx`, which runs the Supabase and Netlify tools | `node --version` |
| Google Chrome | The dashboards, and the report's own test | |
| Claude in Chrome | Filling the IKEA cart | The extension is connected |
| Pillow, only for new photos | `product_photo.py` | `python -m pip install pillow` |

The rest of the scripts use only what Python brings.

### The code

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

## 2. The mailbox

A mailbox of the BDI, with two-step verification on. In Gmail, create an app password at https://myaccount.google.com/apppasswords.
It is shown once. The person keeps it in the BDI's password manager and pastes it in Supabase in step 5.

## 3. The Supabase project

Create the account at https://supabase.com with that mailbox, then `New project`, in a region of western Europe.
Keep the database password in the password manager.
`<ref>` is the code in the address of the dashboard.

## 4. The database

```
npx supabase@2.109.1 login
npx supabase@2.109.1 link --project-ref <ref>
npx supabase@2.109.1 db push --linked --dry-run
npx supabase@2.109.1 db push --linked
```

The person runs `login`, which opens the browser. `link` replaces the old project of this folder.
The push creates the tables, the rules, the products, the prices, the steps and the FAQ.

All of them were applied in December 2026 to an empty local database, and its products came out equal to `catalog.json`. NOT TESTED on an empty project of Supabase. If a migration fails, read which one and correct the cause with a new project, because nothing is lost yet. Do not switch off a rule to get past it.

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

## 5. The sign-in codes

In `Authentication` (the menus move from time to time; look for these names):

1. SMTP settings: on. Sender and user: the BDI mailbox. For Gmail, host `smtp.gmail.com`, port 465. The person pastes the app password.
2. Email OTP length: 6.
3. Templates "Confirm signup" and "Magic link": write `{{ .Token }}` where the code goes, in both, and take the link out. Put the code in the subject too: it shows in the phone's notification. Use simple HTML, because Outlook breaks the rest.
4. Rate limits: raise the emails per hour, above the number of students you announce to.

## 6. The page

In the dashboard, copy the project URL and the PUBLISHABLE key. Paste them in `SUPABASE_URL` and `SUPABASE_ANON`, in `deploy/index.html` AND in `deploy/admin.html`.
Then change the values of the cycle: `close-and-open-cycle.md`, "Part 2. Prepare, with the site closed".

Run `python check_catalog.py` and `status.py`. The block ACCESS must be all OK before anybody receives the link.

## 7. Netlify

Create the account with the same mailbox. Drag `deploy/` onto the page. Change the name of the project BEFORE sharing the link.
Put the new address in the `Site` link of `admin.html` and in the messages of `reports/build_orders_report.py`, and publish again: `netlify.md`.

## 8. The rehearsal

`close-and-open-cycle.md`, "Part 3. Rehearse". The site is not ready until a code has reached an address that had never signed in.

## Handing over to the next team

- Give them the accounts through the password manager, never through a chat. They change the passwords and the recovery phone.
- Add their emails to `admins`, let them sign in, and only then delete those who leave.
- Give them the address of the repository, https://github.com/osmaza17/ikea-bdi. This skill travels inside it. The reports and the exports of each cycle are not there, because they are private: hand them over apart.
- Revoke the access tokens of the computers that stop working on it: Supabase `Account`, `Access Tokens`; Netlify `User settings`, `Applications`.
- Tell them what is personal data and where the archive of each cycle is.
- The bank is the Treasurer's. Ask them for the IBAN and the exact holder.
