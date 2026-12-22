# Buying, receiving and claiming

The cart itself is `ikea-cart.md`.

## The store and the channels

Choose ONE store that has almost everything: two stores are two deliveries. Run `python .claude/skills/ikea-bdi-manager/scripts/ikea_check.py` and compare its stock with the units of `cart_list.py`.
Codes: Vélizy 285, Thiais 432, Évry 082. For another store use `--stores`; the codes are in `localStorage['nav-sortedstores_FR']` on ikea.fr.

Decide with the person how each product travels:

| Channel | What | In the cart |
|---|---|---|
| Truck | Almost everything | Yes |
| Click & Collect, by car | The plates and bowls OFTAST: IKEA never delivers them | No: `--without plate-oftast,soup-plate-oftast,bowl-oftast` |
| Bought loose in the store | The odd FÄRGKLAR mug | No: `--minus mug-fargklar=1` |
| Not bought | What the BDI already has in its local | No: `--minus <id>=<units>` |

A product that cannot be bought anywhere is refunded: `orders-and-payments.md`.
Write down everything that you leave out of the cart, with its units: the cart will not remember it.

## Paying

The person pays, with the Treasurer beside them. Remind them:

- The bank's card limit takes days to raise. Ask one week before.
- The exact address of the storage room, a French phone, the BDI's billing data.
- A morning slot, about one week before the pickup day, and the room already booked.

THE SAME DAY, compare the confirmation email and the invoice with the cart: products can disappear when paying. The email says what comes by truck and what comes by post.

## Receiving

Prepare a table with reference, product, units on the truck, and an empty column to count. Leave out what comes by post or was bought in the store, so that it is not taken for a shortage.
Count before signing, photograph every page of the delivery note, and count again calmly. The second count is the one for the claim.
The claim goes to the store that sent the order, with the invoice, the delivery note and the IKEA Family code.
