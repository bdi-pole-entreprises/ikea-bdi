# Installing: the computer, the accounts and the page

From a computer with nothing on it to a site that works, for a person who has never programmed.
IT INSTALLS ONLY WHAT IS MISSING. Check first, say what is there and what is not, and touch nothing that works.

In this file: "The computer", "The accounts and the page, from zero", "Handing over to the next team".

## When to call another mode

| If | Read also |
|---|---|
| everything is installed, and the cycle has to be prepared or rehearsed | `cycle.md` |
| something has to be published, or a command of Supabase fails | `website.md` |
| the person asks what the pieces are for | `website.md`, "How the site is built" |


## The computer

Each person who manages the site does this once on their computer. It takes no knowledge: you run the commands, and they accept the windows.
This skill travels inside the code, so whoever only has Claude Code asks it first: "Install Git and download https://github.com/bdi-pole-entreprises/ikea-bdi".

### 1. See what is missing

Run every check of the table and show the result as a list: installed, with its version, or missing.

| Program | For | Check | Windows | Mac |
|---|---|---|---|---|
| Git, required | Downloading the code and saving each change | `git --version` | `winget install -e --id Git.Git` | `xcode-select --install` |
| Python 3.14, required. From 3.11 on, it works | The checks, the local page, the report | `python --version` | `winget install -e --id Python.Python.3.14` | `brew install python@3.14` |
| Node.js, the LTS version, required | `npx`, which runs the Supabase and Netlify tools | `node --version`, 20 or later | `winget install -e --id OpenJS.NodeJS.LTS` | `brew install node` |
| Google Chrome, required | The dashboards, the IKEA cart and the report's own test | Below | `winget install -e --id Google.Chrome` | `brew install --cask google-chrome` |
| Claude in Chrome, the extension, required | Working in those pages for the person, above all in the IKEA cart | Below | The person adds it: https://claude.com/chrome | The same |
| Pillow, only for new photos | `product_photo.py` | `python -c "import PIL"` | `python -m pip install pillow` | `python3 -m pip install pillow` |

- CHROME on Windows: `powershell -NoProfile -Command "(Get-Item 'C:\Program Files\Google\Chrome\Application\chrome.exe').VersionInfo.ProductVersion"`. On a Mac: `ls /Applications | grep Chrome`.
- THE EXTENSION: ask your browser tools for the open tabs. If you have no browser tools, the person writes `/chrome` in Claude Code, which shows the state of the connection, or starts it again with `claude --chrome`. It needs a paid plan of Claude, and the same account in the extension and in Claude Code.
- On Windows, `python` may open the Microsoft Store instead of answering. That means that Python is missing.
- On a Mac, the command of Python is `python3`. If `brew` is missing, give the person the installers of https://www.python.org/downloads/ and https://nodejs.org, instead of installing Homebrew for this.
- No `winget`: the installers are at https://git-scm.com/downloads/win, https://www.python.org/downloads/, https://nodejs.org and https://www.google.com/chrome/.

### 2. Install it

1. Say what you are going to install and from where, and ask for ONE yes for the whole list.
2. Install one program at a time. Windows may open a window that asks for permission: the person accepts it.
3. A program that was just installed is not found by a terminal that was already open. Close Claude Code, open it again in the same folder, and go on.
4. PROVE IT: run every check again. The list has to be complete before you go on.

The commands for Mac are NOT TESTED. The packages of `winget` exist, and the scripts of this project were run with Python 3.11 and 3.14.

### 3. Download the code

It is at https://github.com/bdi-pole-entreprises/ikea-bdi, and anyone can read it. Only the people its owner invites can change it.

```
git clone https://github.com/bdi-pole-entreprises/ikea-bdi.git
```

It belongs to the GitHub account of the BDI, so whoever signs in with that account can save changes. To let a personal account do it, add it in `Settings`, `Collaborators`, and accept the invitation that arrives by email.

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

If the person has the code as a loose folder, without `.git`, clone the repository beside it and work in the clone. Ask before you delete the old one.

### 4. Connect the accounts

The person signs in once for each tool, in a REAL terminal window and not through `!` nor through your own shell. The tools notice an assistant and refuse to ask anything. Open the window for them:

```
powershell -NoProfile -Command "Start-Process cmd -ArgumentList '/k','npx --yes supabase@2.109.1 login --agent no'"
powershell -NoProfile -Command "Start-Process cmd -ArgumentList '/k','npx --yes netlify-cli login'"
```

They press Enter, sign in with the BDI's account in the browser and, for Supabase, copy the code back into the window. Nobody pastes a code or a token in the chat.
The proof: `npx supabase@2.109.1 projects list` and `npx netlify-cli status`.

Then link this folder with the database, and look at it:

```
npx supabase@2.109.1 link --project-ref <ref>
```

`<ref>` is the code of letters in the address of the project in Supabase.

### 5. The proof

The computer is ready when all of this is true. Show it to the person line by line:

- every check of the table answers;
- `git remote -v` shows the repository, and `git status` is clean;
- `projects list` and `netlify-cli status` show the accounts of the BDI, and not personal ones;
- `status.py` ends without a `FAIL`;
- you have opened the live page in Chrome with your browser tools.


## The accounts and the page, from zero

For a new team, a new account or a lost project. Do it with days to spare, never in the week of the announcement.
The accounts belong to the BDI and not to a person. Nothing is transferred from a personal account.

The person creates each account, accepts its terms and types every password. You guide, and you do the rest.
There are seven stages, the same ones as in the handover report. "The computer" comes before them. Look first at which stages are already done, and start at the first one that is not. Finish and prove each one before the next.

### Stage 1. The mailbox

A mailbox of the BDI, with two-step verification on. The person saves its backup codes, and the recovery email and phone are those of somebody who stays in the BDI. In Gmail, create an app password at https://myaccount.google.com/apppasswords.
FIX THE PASSWORD OF THE MAILBOX FIRST: changing it later revokes every app password, and the codes stop. It happened on 24 12 2026. The way out is a new app password, pasted in `SMTP Settings`.
It is shown once. The person keeps it in the BDI's password manager and pastes it in Supabase in stage 4.

### Stage 2. The Supabase project

Create the account at https://supabase.com with that mailbox and a password, not with "Continue with GitHub", which would open the account of whoever is signed in there.
If the browser already has a personal session of Supabase, sign out first: the sign-up page opens the dashboard of that session.
Then an organization on the free plan, and `New project`, in a region of western Europe. Paris is `eu-west-3`.
IN "DATA ACCESS", TICK "Enable Data API" AND "Grant API access to new tables automatically". The second one can come unticked. The migrations give no read permission of their own on `orders` and `settings`, so without it the page cannot read them.
The orange notice about RLS is expected: the migrations turn RLS on in the seven tables.
The check, after stage 3: `status.py`, block ACCESS, all OK.
Keep the database password in the password manager.
`<ref>` is the code in the address of the dashboard.

### Stage 3. The database

```
npx supabase@2.109.1 login
npx supabase@2.109.1 link --project-ref <ref>
npx supabase@2.109.1 db push --linked --dry-run
npx supabase@2.109.1 db push --linked
```

The person runs `login`, in the window that "Connect the accounts" explains. `link` does not replace an old project of this folder: with version 2.109.1 it stops with `AlreadyExists ... supabase/.temp`, and THE FOLDER STAYS LINKED TO THE OLD ONE. Move `supabase/.temp` out of the folder and link again.
Before the push, read `supabase/.temp/project-ref`: it must be the `<ref>` of the new project.
`link` and `db push` may ask for the database password. The person puts it in the variable `SUPABASE_DB_PASSWORD` of their terminal, never in the chat.
The push creates the tables, the rules, the products, the prices, the steps and the FAQ, in a few seconds. The many `NOTICE ... does not exist, skipping` are normal.

Tested on 22 December 2026 on a new, empty project of the free plan: every migration applied, 51 products (50 since the migrations of 30 December 2026), 13 questions of the FAQ, 5 steps, and the site CLOSED, because the date that the files bring is in the past.
If a migration fails, read which one and correct the cause with a new project, because nothing is lost yet. Do not switch off a rule to get past it.
The project can also be created by command: `npx supabase@2.109.1 projects create "<name>" --org-id <id> --region eu-west-3`, with the id that `orgs list` gives. The free plan allows two active projects.

Then, in the SQL Editor:

```sql
-- the migrations bring an invented address as a placeholder
delete from public.admins;
insert into public.admins (email) values ('<first admin>'), ('<second admin>');
-- closed until the rehearsal is done: a date in the past
update public.settings
   set deadline = now() - interval '1 day',
       max_per_person = 300, delivery_fee_rate = 0.05;
select * from public.admins;
```

### Stage 4. The sign-in codes

ONLY SUPABASE IS NEEDED: it creates each code, sends it through the mailbox of stage 1 and checks it. No other service takes part.

In `Authentication`, IN THIS ORDER, because the templates and the limit of emails stay locked until the SMTP is saved:

1. `Emails`, `SMTP Settings`: on. Sender and user: the BDI mailbox. For Gmail, host `smtp.gmail.com`, port 465. The person pastes the app password. A yellow notice says that Gmail is for personal mail: it is expected, and the September 2026 cycle ran that way.
2. `Emails`, `Templates`, "Confirm sign up" AND "Magic link or OTP": subject `Ton code BDI x IKEA`, and as body the whole file `supabase/email_templates/sign_in_code.html`, the same in both. It carries `{{ .Token }}`, which is where the code goes. Tested on 24 December 2026 through a real mailbox: the code reached Gmail and an Outlook address of the school in seconds, in the inbox and not in spam.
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

### Stage 5. The page

In the dashboard, copy the project URL and the PUBLISHABLE key. Paste them in `SUPABASE_URL` and `SUPABASE_ANON`, in `deploy/index.html` AND in `deploy/admin.html`.
Then change the values of the cycle: `cycle.md`, "Part 2. Prepare, with the site closed".

Run `python check_catalog.py` and `status.py`. The block ACCESS must be all OK before anybody receives the link.

### Stage 6. Netlify

Create the account with the same mailbox. If the browser has a personal session of Netlify, sign out first. Drag `deploy/` onto the page, or a zip with `index.html` at its root. Change the name of the project BEFORE sharing the link.
MAKE IT PUBLIC: a new project is PRIVATE, and only the team sees it. `Manage`, `General`, `Project visibility`, `Edit visibility`, `Customize this project's visibility`, `Public`, `Save`. The check: `status.py` reads the live page without any session, so its last block says OK.
THE BADGE STAYS: since December 2026 only the paid plans can hide "Powered by Netlify". It takes the last 50 px of the bottom right corner, so `index.html` keeps the basket (`.mini`) and the foot of the cart (`.cart__foot`) 62 px above the edge. Do not hide it with code. After a change of the page, look at that corner with the basket open and closed.
By command: `npx netlify-cli sites:create --name <name> --disable-linking`, and then "Publishing" of `website.md`.
Put the new address in the `Site` link of `admin.html` and in the messages of `reports/build_orders_report.py`, and publish again: `website.md`, "Publishing".

### Stage 7. The tests and the rehearsal

1. `page_test.py` must end with `FAILS: 0`, and `supabase/test_rules.sql` must give the figure between brackets in each line. Both leave everything as it was.
2. `cycle.md`, "Part 3. Rehearse", with a real person. THE PERSON TYPES THE SIGN-IN CODE: it is a key, and Claude does not type it, even when it can see it in the mailbox. So agree on a moment when they are there.

The site is not ready until a code has reached an address that had never signed in.

### The other two accounts

The page works without them, so they can wait. The person types the passwords and the codes, solves the CAPTCHA and accepts the terms. Claude fills in the rest.

- GITHUB: https://github.com/signup, with the same mailbox. Reloading the form empties it. Sign out of a personal account first. A repository moves from one account to another in `Settings`, `Transfer ownership`: the new account accepts it from an email, within a day, and the old address keeps working.
- IKEA FAMILY: a private account on ikea.com/fr, first name `BDI`, last name `CentraleSupélec`, address 1 rue Joliot-Curie, 91190 Gif-sur-Yvette, store Vélizy. No phone is needed. It has no password: IKEA sends a code to the mailbox, and it lasts 5 minutes.


## Handing over to the next team

- Give them these six things, through the password manager and never through a chat, and check them one by one: the password of the mailbox; its backup codes; the password of the Supabase account; the password of the database, which is another one; the password of Netlify; the password of GitHub. IKEA Family has none, and the app password is already in Supabase. For February 2027 Óscar gives them together with the handover report.
- They may change them, but A NEW PASSWORD OF THE MAILBOX revokes the app password, and the codes stop: stage 1.
- The recovery email and phone of the mailbox are still Óscar's, by his decision of 24 December 2026. When somebody of the BDI takes them, correct this line and "Who to ask" of `SKILL.md`.
- Make them admins of the WhatsApp group of the cycle. Óscar created the one of February 2027, so he does it.
- Add their emails to `admins`, let them sign in, and only then delete those who leave. Read the table first: on 30 December 2026 it held only Óscar and two people of the next team; stage 3 of the report lists the 44 members of 2026.
- Give them the address of the repository, https://github.com/bdi-pole-entreprises/ikea-bdi. This skill travels inside it. The handover report is there too, in PDF. The reports of the orders and the exports of each cycle are not there, because they are private: hand them over apart.
- Revoke the access tokens of the computers that stop working on it: Supabase `Account`, `Access Tokens`; Netlify `User settings`, `Applications`.
- Tell them what is personal data and where the archive of each cycle is.
- The bank is the Treasurer's. The account that the page shows is the one of the BDI, the same every year.
