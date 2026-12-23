# The students: orders, money and pickup

Each student has one order, one payment and one bundle. This mode follows them from the basket to the bag, and to the refund.
What is written here during the payments is what the pickup day uses.

In this file: "Orders and payments", "The pickup day".

## When to call another mode

| If | Read also |
|---|---|
| the site must open again for one person | `cycle.md`, "The closing date" |
| an order changes after the cart was filled | `ikea.md`, "The cart" |
| the day, the groups or the helpers are not decided | `planning.md` |
| a reminder, or the text of another message | `comm.md` |
| a query or the report fails | `website.md` |


## Orders and payments

`paid`, `payment_method` and `"Observations"` are written only in Supabase. Use the safe shape of an update from `website.md`, "Supabase": look, change, read again.

### Marking a batch of payments

The Treasurer sends the list of transfers that arrived. For each one:

1. Find the order by the reference (`PAY_REF_PREFIX` and the name). If it is missing, by the EXACT amount among the unpaid orders.
2. Compare the amount with `items->>'total_charged'`.
3. It matches: `paid = true, payment_method = 'transfer'`.
4. It does not match, or the payer is another person: stop and ask. Do not guess who paid.

```sql
select email, name, (items->>'total_charged')::numeric as total, order_confirmed, "Observations"
  from public.orders where not paid and jsonb_typeof(items->'articles') = 'array'
 order by order_confirmed desc, name;
```

Show the person a table of name, amount expected, amount received and verdict BEFORE you write. Then update and read the rows again.

`paid` means that the BDI counts on the money. It decides what is bought.

### Proof before the bank shows it

An international transfer takes days. If the student sent the bank's document, and it carries this order's reference or its exact amount, the order can be marked paid. Write in `"Observations"`: `Paid according to the proof sent over WhatsApp, not visible in the bank account yet. When it appears, remove this observation.`
With the next batch, look at those rows first: `where "Observations" ilike 'Paid according to the proof%'`. A word without a document is not a proof.

### People who cannot make a transfer

The payment is in euros. Whoever has a bank that charges for the transfer writes BEFORE sending it. In this order:

1. A trusted person of their country collects the money there and sends one transfer per student, with each reference.
2. A relative pays from their own account, with the reference.
3. Cash at the pickup. It is the last resort, because the BDI advances the money: `payment_method = 'cash'`, and `paid = true` only if the team decides to buy it.

When another person pays, `"Observations"` says `Paid by a relative from another account, which is why the name on the transfer does not match.`, with no name.

### The list for the students' group

After each batch, the group receives a new and complete list, which replaces the last one. The students cannot see the bank account, so without it each of them writes to ask.
EVERY STUDENT READS IT. Names and the condition in a parenthesis. No amounts, no emails, no payer's name.

This query writes the three blocks, ready to paste. It only reads:

```sql
with o as (
  select name, paid, order_confirmed, payment_method, cash_in_safe_at, coalesce("Observations", '') as obs
    from public.orders where paid or order_confirmed
), b as (
  select case when not paid then 1 when obs ilike 'Paid according to the proof%' then 2 else 3 end as block,
         '• ' || name || case
           when not paid then ''
           when obs ilike 'Paid according to the proof%' then ' (sent the proof, not seen in the bank yet)'
           when obs ilike 'Paid by a relative%' then ' (paid by a relative)'
           when payment_method = 'cash' and cash_in_safe_at is null then ' (pays in cash on arrival)'
           else '' end as line, name
    from o
), t (block, title) as (values
  (1, '🔺 NEITHER CONFIRMED NOR TO VERIFY 🔺'), (2, '⚠️ PAYMENTS TO VERIFY ⚠️'), (3, '🟢 CONFIRMED PAYMENTS 🟢'))
select string_agg(title || E'\n' || lines, E'\n\n' order by block) as message from (
  select t.block, t.title, coalesce(string_agg(b.line, E'\n' order by lower(b.name)), '• Nobody') as lines
    from t left join b using (block) group by t.block, t.title) x;
```

| Block | It means | The student has to |
|---|---|---|
| 🔺 NEITHER CONFIRMED NOR TO VERIFY 🔺 | Order confirmed, with no transfer and no proof | Pay, or send the proof |
| ⚠️ PAYMENTS TO VERIFY ⚠️ | There is a proof, and the money is not in the account yet | Wait |
| 🟢 CONFIRMED PAYMENTS 🟢 | Done. Whoever pays in cash on arrival is here too, and the list says so | Nothing |

1. Mark the whole batch first: the list only knows what is in the database.
2. Put the three blocks inside the model of `messages.md`, "The list of payments for the WhatsApp group", with the date.
3. PROVE IT: the names of the list are as many as `select count(*) from public.orders where paid or order_confirmed;`, and there is no figure and no payer in it.
4. Give it as plain text, in one block to copy. The person sends it.

A basket that is not confirmed is not in the list. That person receives a reminder: `comm.md`, "The reminders".

### Reopening one order

The student confirmed by mistake, and the site is still open:

`update public.orders set order_confirmed = false where email = '...' and order_confirmed returning email, order_confirmed;`

They reload the page, correct the basket and confirm AGAIN by themselves. The amount changes: compare it with what they had paid.
If the site is closed, the date must move too: `cycle.md`, "The deadline and the admins".

### Correcting an order that is already paid

Only while the IKEA order is not placed. Prefer reopening it, so that the student does it.
If it must be done by hand, it is an update of `items`, and it is easy to get wrong:

1. Save a copy of the row.
2. Rebuild `articles` by `id`, never by position. Recompute `subtotal` of each line, `total_units`, `subtotal_charged`, `total_ikea`, `delivery_fee` and `total_charged`. The fee is recomputed on the new basket.
3. Match the email AND the old `total_charged` AND `paid`. One row.
4. Leave `paid` and `order_confirmed` alone.
5. Write in `"Observations"` what changed and what is owed.
6. If the IKEA cart is already full, correct it the same day: `ikea.md`, "The cart".

### Refunds

They are given in cash, on the pickup day. Keep one list and check it against the cash box.

| Reason | Amount |
|---|---|
| A product ran out | Its price charged, and its part of the delivery fee. Agree the rule before the first case |
| The student takes something out before the purchase | The difference between the two totals, fee included |
| The price went down (`corrected_price`) | The difference in the products, without the fee. Query 12 |
| They sent too much | The excess |

When it is paid, say so in `"Observations"`.

A product that ran out is not replaced by another one. The only swap is the same product in another colour at the same price.

### After a late order

Whoever ordered after the closing needs all of this, or two records will disagree:

1. `paid`, `payment_method`, and an observation that the page was reopened.
2. Their units in the IKEA cart.
3. The closing date back in the past.
4. A new offline report, if there was one.

IF IKEA IS ALREADY PAID when their money arrives, nothing of theirs is coming. Do not mark `paid` yet: tell the team, who choose between giving the money back and buying it in the store, on the trip for the plates, if everything is in stock there. Then write the choice in `"Observations"` and tell the student.

### The accounts at the end

`purchase_totals` gives what was charged and the cost at IKEA prices. Compare it with the bank, the cash and the invoice. The invoice is the truth about the cost, because products can disappear between the cart and the payment.


## The pickup day

### The admin page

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

### The offline report

```
python reports/build_orders_report.py
```

It writes the admin page with the data frozen inside, in Downloads and in the folder above `<CODE>`. It opens on a phone without a connection, and it cannot tick anything. It needs the CLI login: `website.md`, "Supabase".
IT IS PRIVATE. It holds emails, phones and rooms. Do not publish it, do not put it in `deploy/`, do not send it to the students.
It is a photograph: run it again after any change. `--selftest` checks the script without the database.

### Before

- [ ] AT LEAST THREE OR FOUR HELPERS, confirmed by name before the week starts: one takes the money, one ticks, the others look for the products. With fewer, the queue gets very long, above all behind those who ordered a lot.
- [ ] Each helper is in `admins` and has signed in on their own phone, one or two days before.
- [ ] A new report on two phones, in case the wifi fails.
- [ ] Bags with a name, or the products sorted by category.
- [ ] The list of who still owes money, and of who is owed. Change for 50 and 100 € notes.
- [ ] The groups by time: paid orders only, as many people per half hour as the team can serve. Write "The message of the pickup" of `messages.md`, with names and hours, and no other data.
- [ ] For the storage, who arrives when: `select name, room, arrival_date from public.orders order by arrival_date;`. That column is text.

```sql
select name, room, (items->>'total_charged')::numeric as total, payment_method, paid, "Observations"
  from public.orders where payment_method = 'cash' or not paid or "Observations" is not null order by name;
```

### During

First the money, then the bundle, then the tick, at that moment and not later. What is missing gets its box ticked on the product line.

### After

- [ ] Who has not come: the filter "Not collected yet". Write to them one by one.
- [ ] The problems of `Summary`: refund, or buy it in the store.
- [ ] Refunds paid and written down. Cash counted against `cash_in_safe_at`.
- [ ] The accounts with the Treasurer: "Orders and payments".
- [ ] The report frozen with the label of the cycle, kept in private.
- [ ] What went wrong, written for the next team, and this skill corrected where it was wrong.
