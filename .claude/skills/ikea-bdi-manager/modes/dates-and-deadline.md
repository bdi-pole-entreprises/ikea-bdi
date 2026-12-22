# Dates, deadline, admins, and the weeks while the orders are open

Closing a cycle for good and opening the next one is `close-and-open-cycle.md`.

## The dates, counted backwards

Start from the integration week (`SI` in the BDI's calendar) and go back:

| When | What |
|---|---|
| Integration week, a weekday near its start | Pickup |
| About a week before | The truck arrives, in the morning |
| Four to six days before the truck | The order is paid at IKEA |
| Two or three days before the order | Orders close, on a Sunday at 20:00 |
| A week before the order | The Treasurer asks the bank for a higher card limit |
| Two or three weeks before the closing | Announcement, with the site already rehearsed |
| A week before the announcement | Catalogue, prices and rules are final |

Holidays and exams move these dates: the bank, the DPIET and the helpers do not work at Christmas. Say which step is at risk.

## The closing date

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

LETTING ONE LATE PERSON IN: write a date some hours ahead, wait until they confirm, and put the old date back the same day. Meanwhile anybody can order. Do it only while the IKEA order is not placed. Then follow "After a late order" in `orders-and-payments.md`.

After writing it, prove it: run `status.py`, which reads the date from outside, and reload the page.

## The admins

```sql
insert into public.admins (email) values ('...') on conflict do nothing;
delete from public.admins where email = '...';
```

It works at once. An admin sees the email, the phone and the room of every student: tell them.

## While the orders are open

Look at the site once a day. The day of the announcement, look at the sign-in emails too: `Authentication`, `Logs`.
How it goes: `select * from public.purchase_totals;`.
Who has a basket but has not confirmed, for the reminder:

```sql
select email, name, (items->>'total_charged')::numeric as total from public.orders
 where not order_confirmed and jsonb_typeof(items->'articles') = 'array'
   and jsonb_array_length(items->'articles') > 0 order by updated_at desc;
```

Emails to many students go in blind copy.
