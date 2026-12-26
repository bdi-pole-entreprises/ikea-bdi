# Helping the team decide

For the questions with no single right answer: the process, the dates, the money, the rules and the logistics.
THE TEAM DECIDES. You bring the facts, a recommendation and its price. Then the mode of each task carries it out.

## How to help

1. ONE QUESTION AT A TIME. Say what is being decided, and by when it has to be closed. If several are open, start with the one that blocks the others: storage and dates come before the truck, the catalogue before the announcement.
2. GET THE FACTS BEFORE THE OPINION, and look at them now: the figures of past cycles (below, and `orders_archive`), prices and stock with `ikea_check.py`, today's orders in `purchase_totals`, the BDI's calendar, exams and holidays. Ask the person only what you cannot look up, and few things: how many arrive, who can help, who has a car, how much money the BDI can put in.
3. TWO OR THREE REAL OPTIONS, no more. For each: what it costs in euros, hours and people, and what happens if it goes wrong.
4. RECOMMEND ONE, with its reason in two sentences, and say what would change your mind. "It depends" is not an answer.
5. SAY WHAT YOU DO NOT KNOW. Mark each figure as seen today, taken from a past cycle, or estimated. Never invent a price, a rule of the school or a date.
6. AFTER THEIR YES, write the decision, its date and its reason in the team's own document, and carry it to every place that depends on it: next table.

Money is decided with the Treasurer, and the announcements with the VP Comm. Say so when a choice needs them.

## A decision is not finished until it is where it acts

| Decision | Where it goes | Mode |
|---|---|---|
| Products, prices | `catalog.json` and `products` | `catalogue.md` |
| Fee, cap | `settings`, and the two values of `index.html` | `website.md`, "Supabase", `cycle.md`, "Closing and opening" |
| Deadline | `settings` | `cycle.md`, "The deadline and the admins" |
| A rule of payment, refund or stock | The FAQ, in both languages, and the message to the students | `website.md`, "Supabase" |
| Store, truck, storage | The order at IKEA | `ikea.md`, "Buying, receiving and claiming" |
| Day, groups, helpers | The message to the group | `students.md`, "The pickup day" |
| Dates of the emails and the reminders | The messages for the VP Comm | `comm.md` |

AFTER THE ANNOUNCEMENT, a change touches people who already ordered. Before you recommend one, count them, and say who has to be told, and who pays or is refunded.

## The figures of past cycles

| Cycle | Orders | Units | Charged to the students |
|---|---|---|---|
| September 2025 | 77 | 1580 | 7481 € |
| February 2026 | 27 | 360 | 1681.50 € |
| September 2026 | 55 | 944 | 4849 € |

In September 2026 the goods cost 4550.17 €. The fee and the rounding left 298.83 €, and the truck cost 300 €.

## What is usually decided, and the starting point

| Question | Recommended | What to weigh |
|---|---|---|
| Which products? | The list of the last cycle | One model and one colour each. More models make the distribution slower |
| New requests once it is open? | No | Each one reopens the catalogue, the stock and the message |
| Which store? | One, Vélizy if it has nearly everything | Two stores are two deliveries. Check the stock with the real units |
| Which cap? | 300 € per person | A big order is a big risk if the person never comes |
| Out of stock? | Refund. Only another colour at the same price is a swap | Looking for substitutes takes hours of messages |
| Someone arrives early? | They wait. Exceptions in private | Sheets and towels can be given before |
| Cash? | The last resort, after an intermediary | The BDI pays IKEA before it has the money |
| Where to store? | September: the room of someone who arrives late and agrees. February: the music room of Bouygues, E.009, the second one from the entrance, asked to the DPIET (the truck unloads at the entrance of Bouygues, 1 rue Joliot-Curie), with the distribution right in front of it, beside the museum. If they refuse, Césal lent a common room of Résidence 1 in February 2026: direction@cesal.fr | It must exist BEFORE the truck is ordered. The DPIET refuses vague or late requests |
| Which car for the plates? | The team's own cars | IKEA does not deliver the plates and the bowls. The van of the FACS is the last option, because it asks for a deposit: `ikea.md`, "The trip to the store" |
| Bags ready, or picked on the spot? | Ready, if there are people the day before | More work before, faster pickup |

## Does the fee pay the truck?

Calculate it each cycle, because the truck costs the same for few orders as for many:

`left over = charged to the students - cost of the goods at IKEA - delivery`

With the 5 % fee and the rounding, about 6.5 % of the goods is left. A truck of 300 € is paid from about 4600 € of goods. The February cycles are far below: with some 1600 € of goods, about 100 € are left and 200 € are missing.
Look at IKEA's delivery price of the day first, and put these options in front of the Treasurer:

| Option | Price | Risk |
|---|---|---|
| The BDI pays the difference. DECIDED for February 2027 | About 200 € | None for the students. Tell the Treasurer the amount before opening |
| A higher fee | Some 17 % in February | The products stop being cheap, and it has to be explained |
| Click & Collect with cars | Petrol, and half a day of two or three people | Everything has to fit, and be in stock in one store |

Never change the fee once the page is open: the orders already made keep the old one.

## The dates

Start from the integration week (`SI` in the BDI's calendar) and go back:

| When | What |
|---|---|
| Integration week, a weekday near its start | Pickup |
| About a week before | The truck arrives, in the morning |
| Four to six days before the truck | The order is paid at IKEA |
| Two or three days before the order | Orders close, on a Sunday at 20:00 |
| A week before the order | The Treasurer asks the bank for a higher card limit |
| Two or three weeks before the closing | Announcement, with the site already rehearsed |
| A week before the announcement | Catalogue, prices and rules are final, and the new WhatsApp group exists |

Holidays and exams move these dates: the bank, the DPIET and the helpers do not work at Christmas, and the school opens again on Monday 4 January 2027. Say which step is at risk.

How to choose them:

- FIX THE PICKUP DAY FIRST, and count backwards. When the time does not fit, shorten the ordering period and not the margin between the truck and the pickup: a late truck has no remedy.
- THE PICKUP: a weekday, when most have arrived, and not the day after a party, a trip or a match. Not a weekend on campus: the new students have no card yet, and security does not let them in.
- FEBRUARY 2027 IS FIXED BY THE PROGRAMME OF THE BDI, and it breaks that rule: the pickup is on SUNDAY 31 JANUARY, FROM 11:30 TO 14:00, in front of the music room of Bouygues. THE DATE MAY STILL CHANGE, because there may be no access to Bouygues on a weekend: ask whether the DPIET has confirmed it before you write it in a message. Integration week goes from Friday 29 January, when Césal receives the new students, to Sunday 7 February. So: ask the DPIET for the access of the students that Sunday, confirm the helpers one by one, because there is a party the night before, and give sheets and towels to whoever cannot wait from the Friday. The orders close on Sunday 17 January at 20:00, the purchase is on Wednesday 20 and the truck comes on Monday 25 or Tuesday 26: a delay of one week misses the pickup. Annex 4 of the report has the whole calendar.
- THE CLOSING: a Sunday evening. People have time, and there are one or two days of grace before buying.
- THE ANNOUNCEMENT: three weeks before the closing. Two are enough in February, when Christmas is in the way.
- TWO DATES THAT DEPEND ON OTHERS and are asked for first: the storage room and the card limit.
- THE LIST OF THE NEW STUDENTS, which the first email needs, reaches the SecGen or the President of the BDI from the international office. Ask them for it, and not the office.

Give the calendar as a table with date, action and who does it, check each weekday with a real calendar, and mark the steps at risk with a second plan for each.

## The groups of the pickup

NEVER WITH FEWER THAN THREE OR FOUR HELPERS. If the team does not have them, that is the first thing to solve, before the hour and the place.

`people per half hour = helpers at the table x 30 / minutes per person`

Measure the minutes in the first group, or ask the last team. If they do not fit in the time that the programme gives, ask for more time or for more helpers. Do not make the groups bigger.

## When something changes halfway

A late truck, a product that disappears, a helper who fails. Say first what cannot wait today and what can.
Then follow the same steps, with only the options that are still possible, and tell the students once, when the decision is final.
