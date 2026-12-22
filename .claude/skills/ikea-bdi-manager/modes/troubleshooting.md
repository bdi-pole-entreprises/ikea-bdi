# When something fails

Run `status.py` first. It separates the page, the database and the published copy.

| What happens | Look at |
|---|---|
| Products are there, no closing date, nobody can sign in | Supabase is paused: `supabase.md`, "A paused project" |
| No product at all, and an error in the grid | `catalog.json` is broken or missing: `python check_catalog.py`, correct, publish. To gain time, undo the deploy |
| The code does not arrive, to anybody | SMTP: the app password was revoked, or the mailbox reached its daily limit. `Authentication`, `Logs` |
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
| "Site not available" on Netlify | The credits of the month ran out: `netlify.md` |
| "Access token not provided" | The person runs `npx supabase login` in a real terminal |
| Broken accents after a CLI run | The SQL was in the command and not in a UTF-8 file |
| The report stops and names an anchor | `admin.html` changed one of its five strings: `reports/ORDERS REPORT GENERATOR.md` |
| `ikea_check.py` has no stock for anything | IKEA changed its public client id. The script says where to find it |
| The page works on the computer and shows an old copy | Another local server is still alive on port 8791: `netstat -ano`, then stop that process |

## If personal data is exposed

1. Close the door. For a table: `revoke select on public.<table> from anon, authenticated;`. For a file: take it out of `deploy/` and publish again, then delete the old deploy in Netlify, because it keeps its own address.
2. If a secret key leaked, create a new one and disable the old one in the dashboard, `Project Settings`, `API Keys`.
3. Check from outside with `status.py`.
4. Tell the person in charge: what, since when, how many people. In the EU, a leak of personal data can have to be reported within 72 hours. That decision is not yours: say it and let them ask the school.
5. Restore the access little by little, with the check of `architecture.md`.

## If you do not find the cause

Reproduce it as the person did: same page, a private window, a phone. Read the console of the browser and `Logs` in Supabase. Change one thing at a time.
If the orders are open and it takes long, undo the last deploy, tell the group that nothing is lost, and move the closing date if needed.
