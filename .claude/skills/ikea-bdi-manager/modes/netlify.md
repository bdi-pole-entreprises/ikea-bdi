# Netlify: publishing the site

Publish only after a change inside `deploy/`. A change in Supabase is live at once and needs no deploy.

## Before

1. `python check_catalog.py` must say OK. With a broken `catalog.json` the page shows no product and nobody can sign in.
2. If you changed `admin.html`: `python reports/build_orders_report.py --selftest`.
3. Look at the page on this computer: `start-server.bat`, or `python -m http.server 8791` INSIDE `deploy/`, then http://127.0.0.1:8791/. Opening the file directly does not work, because the catalogue does not load. Stop the server afterwards.
4. `python .claude/skills/ikea-bdi-manager/scripts/status.py --offline` must say that `deploy/` holds only the files of the site.

`index.html`, `admin.html`, `catalog.json` and the photos travel together. A deploy replaces the whole site.

## Publish

BY HAND, the usual way: `https://app.netlify.com`, the project, `Deploys`, and drag the folder `deploy/` onto the box. A zip works too if `index.html` is at its root. With Claude in Chrome, make the zip in a temporary folder and upload it there.

BY COMMAND, after the person has run `npx netlify-cli login` once:

```
npx netlify-cli deploy --prod --no-build --dir deploy --site <site name or id> --message "<what changed>"
```

Without `--prod` it makes a draft with its own address, which is a good rehearsal. The options were checked in the CLI help; a real deploy this way is NOT TESTED here.

BY API, for an automation, with a personal token in a variable: `POST https://api.netlify.com/api/v1/sites/<site id>/deploys`, the zip as body and `Content-Type: application/zip`; then `GET /api/v1/deploys/<id>` until `state` is `ready`. From the official docs, NOT TESTED here.

## After

Run `status.py`. Its last block compares the live site with the files.
Netlify rewrites some lines by itself: `admin.html` becomes `/admin`, and it adds a comment and `meta` tags. The script already ignores them. Any other difference is an old copy.
Then open the live page: the products, the closing date, both languages.

## Undo

In `Deploys`, open the last good deploy and press `Publish deploy`. It is immediate, it costs nothing and it does not touch the database. By API: `POST /api/v1/sites/<site id>/deploys/<deploy id>/restore`.
Netlify deletes old deploys after 30 days on the free plan, so the folder on disk is the real copy.
Then correct the files in `deploy/`, or the next deploy brings the error back.

## Limits of the free plan

Read in the official pages in December 2026; check them before you count on them.

- 300 credits a month, and each production deploy costs 15: about 20 deploys a month. Drafts and undoing cost nothing. When the credits run out the site stops until the next month, so group your changes.
- One member only. The team shares the BDI's own account.

## The address

`Project configuration`, `Change project name`. The address changes at once and the old one stops working. So choose the name BEFORE sharing the link.
After a change, correct the `Site` link in `admin.html`, the messages in `reports/build_orders_report.py`, the emails to the students and any note with the link. Then deploy and run `status.py`.
