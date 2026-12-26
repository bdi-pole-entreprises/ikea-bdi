# Buying at IKEA

What happens once the orders are closed: the products are added up, put in the cart, paid, received and claimed.
What is sold and at what price was fixed before, in `catalogue.md`.

In this file: "The cart", "Buying, receiving and claiming".

## When to call another mode

| If | Read also |
|---|---|
| a product or a price has to change, or left ikea.fr | `catalogue.md` |
| there is a choice of store, channel or truck to make | `planning.md` |
| somebody pays or leaves when the cart is full | `students.md` for their order, then back here: list, cart and `CHECK` again |


## The cart

Do it when the orders are closed and the payments are marked. Three parts, in this order. Each one ends with numbers that agree, or you do not go on.

### The two amounts

| Amount | What it is | Compare it with |
|---|---|---|
| WHAT THE BDI PAYS IKEA | Units by IKEA's price | The cart and the invoice |
| WHAT THE STUDENTS PAID | Units by the rounded price, plus the delivery fee | The bank and the cash box |

They are never equal: the difference pays the truck. In September 2026 they were 4550,17 and 4849,00 EUR.
If someone says "the cart does not match", ask first which of the two they compared.

### 1. The final list, from Supabase

```
python .claude/skills/ikea-bdi-manager/scripts/cart_list.py --minus <id=units> --out <temporary folder>/list.json
```

- It takes the PAID orders only, and says how many confirmed orders are left out because nobody paid them. Read that number to the person.
- THE OFTAST PLATES, SOUP PLATES AND BOWLS NEVER GO IN THE CART: IKEA does not deliver them. The script leaves them out by itself and marks them `BUY IN THE STORE`. Never add them by hand, also if the person says "all the products".
- `--minus` takes out what the BDI already has or what is bought loose, and `--without <ids>` any other product that is bought in the store: "The store and the channels".
- THE FIRST CHECK is inside: the lines against the units of each order, the list against the view `purchase_cart`, and the students' total against its parts. "The numbers agree" or it stops.
- It needs the CLI login. Without it, run `cart_list.py --sql`, paste that in the SQL Editor, save the result as a file and use `--file`.
- `--cycle <label>` rebuilds the list of a closed cycle.

Show the person the list, the units and the two amounts before you touch the cart.

### 2. Filling

With Claude in Chrome. It takes about a quarter of an hour for 50 products.

1. Open a new tab on https://www.ikea.com/fr/fr/shoppingcart/. The person signs in with the BDI's IKEA Family account. Say which name the page shows. Refuse the optional cookies if the page asks.
2. THE CART MUST BE EMPTY. If it is not, say what it holds and ask before you take anything out.
3. Paste the whole of `scripts/ikea_cart.js` in the page, once.
4. For each product of the list: load the page again, wait some seconds, and run

```js
eval(sessionStorage.cart); await ADD('20239595', 12)
```

- One product per call: a call dies after 45 seconds. Several products fit in one `browser_batch`, each with its own reload.
- ANY ANSWER OTHER THAN `ok`: reload, run `await READ()` and look whether the product is already there. A blind retry adds it twice.
- FÄRGKLAR MUGS ARE SOLD IN PAIRS ONLINE. An odd number is rounded UP without a word. `cart_list.py` stops you if it is odd.

By hand it is the same list, one reference at a time, in "Ajouter par la référence de l'article".

### 3. The second check, on the cart itself

Reload the page and give `CHECK` the content of `list.json`:

```js
eval(sessionStorage.cart); await CHECK({ "20239595": { "id": "kettle-vattentat", "units": 12, "price": 19.99 }, ... })
```

It compares, line by line and in both directions:

| It says | It means | Do |
|---|---|---|
| `MISSING` | It is in the list and not in the cart | `ADD` it |
| `EXTRA` | It is in the cart and not in the list | A plate, a soup plate or a bowl: `SET(ref, 0)`, it is bought in the store. Any other: ask, then `SET(ref, 0)` |
| `UNITS` | The quantity is wrong | `SET(ref, <units of the list>)`: the target, never an increment |
| `PRICE` | IKEA charges another price today | Tell the person. `catalogue.md`, "Prices" |
| `NO DELIVERY` | The truck cannot bring it | Take it out and collect it in the store |
| `TOTAL` | The sum of the cart is not the sum of the list | Correct the lines above first; what remains is a discount or a fee |
| `EVERYTHING AGREES` | Products, units and money are equal | Go on |

After ANY correction, reload and run `CHECK` again. A product in pairs has no `SET`: press its button "Augmenter la quantité de 2" or "Diminuer la quantité de 2", and read the value before each press.

Then check two things by eye: a screenshot of the summary, and three lines chosen at random against Supabase.

### Report to the person

Products, units, WHAT IKEA WILL CHARGE and what the students paid, each with its name. What is not in the cart and where it will be bought. What did not agree and how it was solved.

STOP THERE. Paying is theirs: "Paying".

### If something changes afterwards

The cart does not follow the database. A new payment, a withdrawal or a changed order means: `cart_list.py` again, `SET` or `ADD` on what moved, and `CHECK` again on the whole cart. Do the same on the day of the payment, because products run out while they wait in the cart.

### Tested

ADD, READ, SET and CHECK were tested on the real page in December 2026 with three products, right and wrong lists. The method filled the whole order of August 2026, 51 products.
IKEA can redraw the page. If a function stops finding things, look at the page and correct the script: buttons by their text or `aria-label`, never by coordinates.


## Buying, receiving and claiming

### The store and the channels

Choose ONE store that has almost everything: two stores are two deliveries. Run `python .claude/skills/ikea-bdi-manager/scripts/ikea_check.py` and compare its stock with the units of `cart_list.py`.
Codes: Vélizy 285, Thiais 432, Évry 082. For another store use `--stores`; the codes are in `localStorage['nav-sortedstores_FR']` on ikea.fr.

Decide with the person how each product travels:

| Channel | What | In the cart |
|---|---|---|
| Truck | Almost everything | Yes |
| Bought apart in the store, by car | The OFTAST plates, soup plates and bowls: IKEA never delivers them | No: `cart_list.py` leaves them out by itself |
| Bought loose in the store | The odd FÄRGKLAR mug | No: `--minus mug-fargklar=1` |
| Not bought | What the BDI already has in its local | No: `--minus <id>=<units>` |

A product that cannot be bought anywhere is refunded: `students.md`, "Orders and payments".
Write down everything that you leave out of the cart, with its units: the cart will not remember it.
If another product stops being delivered for good, add its number to `STORE_ONLY` in `cart_list.py` and run `--demo`.

### The trip to the store

There is always one, because of the plates. In September 2026 they were a separate Click & Collect order, collected at the store. Tell the person before they pay, with the list of `BUY IN THE STORE`:

- THE SAME STORE AS THE ORDER, so that the claims go on the same trip. Reserve the plates by Click & Collect first, in an order apart from the truck's: the shelves are often empty.
- THEY NEED A CAR. Recommend their own cars. The van of the FACS, the federation of student associations, is only for when nobody has one: it asks for a deposit, left with the person in charge of the van while it is used. The amount is NOT CONFIRMED, some 600 to 1000 EUR: they ask that person.
- THE PROOF: the units on the receipt are those of the list.

### Paying

The person pays, with the Treasurer beside them. Remind them:

- THE CARD HAS A MONTHLY SPENDING LIMIT, and this order goes over it. The Treasurer asks the office of the bank, explicitly, to raise it, at least one week before. Tell them the total of the cart plus the delivery. In 2025 the BDI lost four days on this.
- The exact address of the storage room, a French phone, the BDI's billing data.
- A morning slot, about one week before the pickup day, and the room already booked.

THE SAME DAY, compare the confirmation email and the invoice with the cart: products can disappear when paying. The email says what comes by truck and what comes by post.

### Receiving

Prepare a table with reference, product, units on the truck, and an empty column to count. Leave out what comes by post or was bought in the store, so that it is not taken for a shortage.
COUNT BEFORE SIGNING, also when there is a hurry: in 2025 and in 2026 the BDI signed first, and had to go to the store by car to claim. Then photograph every page of the delivery note, and count again calmly. The second count is the one for the claim.
The claim goes to the store that sent the order, with the invoice, the delivery note and the IKEA Family code.
