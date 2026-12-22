# Orders and payments

Contents: marking payments, lists, proofs, cash, reopening, correcting an order, refunds, late orders.

`paid`, `payment_method` and `"Observations"` are written only in Supabase. Use the safe shape of an update from `supabase.md`: look, change, read again.

## Marking a batch of payments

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

## Proof before the bank shows it

An international transfer takes days. If the student sent the bank's document, and it carries this order's reference or its exact amount, the order can be marked paid. Write in `"Observations"`: `Paid according to the proof sent over WhatsApp, not visible in the bank account yet. When it appears, remove this observation.`
With the next batch, look at those rows first: `where "Observations" ilike 'Paid according to the proof%'`. A word without a document is not a proof.

## People who cannot make a transfer

The payment is in euros. Whoever has a bank that charges for the transfer writes BEFORE sending it. In this order:

1. A trusted person of their country collects the money there and sends one transfer per student, with each reference.
2. A relative pays from their own account, with the reference.
3. Cash at the pickup. It is the last resort, because the BDI advances the money: `payment_method = 'cash'`, and `paid = true` only if the team decides to buy it.

When another person pays, `"Observations"` says `Paid by a relative from another account, which is why the name on the transfer does not match.`, with no name.

## The list for the students' group

After each batch: who is confirmed, who is being checked, who is missing. Names only. No amounts, no emails, no payer's name.

## Reopening one order

The student confirmed by mistake, and the site is still open:

`update public.orders set order_confirmed = false where email = '...' and order_confirmed returning email, order_confirmed;`

They reload the page, correct the basket and confirm AGAIN by themselves. The amount changes: compare it with what they had paid.
If the site is closed, the date must move too: `dates-and-deadline.md`.

## Correcting an order that is already paid

Only while the IKEA order is not placed. Prefer reopening it, so that the student does it.
If it must be done by hand, it is an update of `items`, and it is easy to get wrong:

1. Save a copy of the row.
2. Rebuild `articles` by `id`, never by position. Recompute `subtotal` of each line, `total_units`, `subtotal_charged`, `total_ikea`, `delivery_fee` and `total_charged`. The fee is recomputed on the new basket.
3. Match the email AND the old `total_charged` AND `paid`. One row.
4. Leave `paid` and `order_confirmed` alone.
5. Write in `"Observations"` what changed and what is owed.
6. If the IKEA cart is already full, correct it the same day: `ikea-cart.md`.

## Refunds

They are given in cash, on the pickup day. Keep one list and check it against the cash box.

| Reason | Amount |
|---|---|
| A product ran out | Its price charged, and its part of the delivery fee. Agree the rule before the first case |
| The student takes something out before the purchase | The difference between the two totals, fee included |
| The price went down (`corrected_price`) | The difference in the products, without the fee. Query 12 |
| They sent too much | The excess |

When it is paid, say so in `"Observations"`.

A product that ran out is not replaced by another one. The only swap is the same product in another colour at the same price.

## After a late order

Whoever ordered after the closing needs all of this, or two records will disagree:

1. `paid`, `payment_method`, and an observation that the page was reopened.
2. Their units in the IKEA cart.
3. The closing date back in the past.
4. A new offline report, if there was one.

## The accounts at the end

`purchase_totals` gives what was charged and the cost at IKEA prices. Compare it with the bank, the cash and the invoice. The invoice is the truth about the cost, because products can disappear between the cart and the payment.
