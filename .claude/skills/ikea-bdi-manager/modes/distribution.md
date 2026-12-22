# The pickup day

## The admin page

It is the address of the site with `/admin.html`. The person signs in with an email that is in `admins`.

| Tab | Shows |
|---|---|
| `Orders` | One card per student: products, money, room, observations. Search, sort, filters such as "Not collected yet" |
| `Products` | Units of each product and who ordered it. It counts unpaid orders too |
| `Summary` | The figures of the cycle, and the problems |

The small tabs above choose the cycle. `Current` is the one in progress. A yellow note says when you look at a closed one.

What can be ticked:

- `Collected`: the student took the bundle.
- `Cash in the safe`: the notes are in the BDI's safe. Only for those who pay in cash. It is not the same as `paid`.
- The box on a product line: it was missing, broken or out of stock.

Unticking one of the first two ERASES its date. Never do it to try the button.
The page refreshes every ten seconds, so several people can work at once. "Not saved" means that the tick was refused. A red line means that the database does not answer.
It cannot change `paid`, `payment_method` or the observations.

## The offline report

```
python reports/build_orders_report.py
```

It writes the admin page with the data frozen inside, in Downloads and in the folder above `<CODE>`. It opens on a phone without a connection, and it cannot tick anything. It needs the CLI login: `supabase.md`.
IT IS PRIVATE. It holds emails, phones and rooms. Do not publish it, do not put it in `deploy/`, do not send it to the students.
It is a photograph: run it again after any change. `--selftest` checks the script without the database.

## Before

- [ ] Each helper is in `admins` and has signed in on their own phone, one or two days before.
- [ ] A new report on two phones, in case the wifi fails.
- [ ] Bags with a name, or the products sorted by category.
- [ ] The list of who still owes money, and of who is owed. Change for 50 and 100 € notes.
- [ ] The groups by time: paid orders only, as many people per half hour as the team can serve. Write the message for WhatsApp with names and hours, and nothing else.
- [ ] For the storage, who arrives when: `select name, room, arrival_date from public.orders order by arrival_date;`. That column is text.

```sql
select name, room, (items->>'total_charged')::numeric as total, payment_method, paid, "Observations"
  from public.orders where payment_method = 'cash' or not paid or "Observations" is not null order by name;
```

## During

First the money, then the bundle, then the tick, at that moment and not later. What is missing gets its box ticked on the product line.

## After

- [ ] Who has not come: the filter "Not collected yet". Write to them one by one.
- [ ] The problems of `Summary`: refund, or buy it in the store.
- [ ] Refunds paid and written down. Cash counted against `cash_in_safe_at`.
- [ ] The accounts with the Treasurer: `orders-and-payments.md`.
- [ ] The report frozen with the label of the cycle, kept in private.
- [ ] What went wrong, written for the next team, and this skill corrected where it was wrong.
