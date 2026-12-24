# Communication: the group, the messages and the reminders

Everything that the BDI tells the students, from the first email to the last call. You write and check it. PEOPLE SEND IT.
The VP Comm sends the emails. The team creates the WhatsApp group of each cycle and writes in it. The one of February 2027 already exists: "Questions & Answers IKEA BDI - February 2027".

In this file: "The group and its link", "The messages for the VP Comm", "The reminders", "The questions of the group".

## When to call another mode

| If | Read also |
|---|---|
| a date, the day of the distribution or a rule is not decided | `planning.md`. Never invent it to go on |
| the closing date moves, or the site has to open or close | `cycle.md`, "The closing date" |
| the link or a text of the page has to be published | `website.md`, "Publishing" |
| the message is the list of payments, or the groups of the pickup | `students.md` |


## The group and its link

Each cycle has its own group, so that nobody reads the dates of the previous one. It exists before "Part 2. Prepare" of `cycle.md`.

1. Ask the person to create the group, with the cycle in its name, and to give you its invitation link: `Invite via link` in the information of the group.
   The page is public, so anybody can read that link. Ask them to turn on the approval of new members, in the permissions of the group.
2. Cut whatever comes after a `?` in the link. It must have the form `https://chat.whatsapp.com/<code>`.
3. Put it in `deploy/index.html`, in the place of the old one. It is there ONCE, and it serves both languages.
4. Publish: `website.md`, "Publishing".
5. PROVE IT on the live page, in French and in English: the button opens WhatsApp with the NAME of the new group. The name is the proof, because an old link opens too. Do not join.
6. Ask the person to revoke the link of the group of the last cycle, with `Reset link`: the old one can still be read in the history of the repository.

Done on 24 December 2026 with the group of February 2027: the button of the live page opens it by its name. Its first admin is Óscar, who makes the next team admins. The link of September 2026 was revoked the same day. Nobody has asked to join yet, so the approval of a new member is NOT TESTED.


## The messages for the VP Comm

The models are in `messages.md`, beside `SKILL.md`: the first email, the reminder, the last call, the unfinished baskets, the email to the DPIET, the short reminder and the FAQ of the group.

1. READ THE FACTS, and do not remember them: the closing date and the cap from `settings`, the address of the live page, the link of the group from `deploy/index.html`. The day of the distribution, the room, the truck, and the name and phone of the VP Rel'Ent come from the person. Ask for all that is missing in one question.
2. Write the messages with those facts. Check each weekday with a real calendar. Keep what the models say about the payment in euros, the proof in private, the fees of the bank and the pickup on campus: each line answers a mistake of an earlier cycle.
3. Save them in a file OUTSIDE `<CODE>`, because they carry a name and a phone and the repository is public.
4. PROVE IT: no square bracket is left except the marker `[IKEA]`, no date is of another cycle, and the closing date is the same in every message and in `status.py`. Open the two links from the text of the first email.
5. Give them to the person with a line for each one: the day it goes out and who sends it. The emails go in blind copy. YOU SEND NOTHING.

If the closing date moves, write the messages again and tell the person which ones have already gone out with the old date.


## The reminders

One message is not enough. The first one gets lost among everything that a new student receives, many leave the order for the last day, and others fill a basket and believe that they have ordered.
ONLY CONFIRMED AND PAID ORDERS ARE BOUGHT, so a student who forgot one of the two finds nothing on the pickup day. The reminders prevent that.

| Reminder | To whom | When | Model in `messages.md` |
|---|---|---|---|
| First | Everybody | A week before the closing | "The reminder" |
| Second | Everybody | Three days before | "The reminder" |
| Unfinished baskets | Only those of the query below | One day before | "The unfinished baskets" |
| Last call | Everybody | The morning of the last day | "The last call" |

Those for everybody go out by email, in blind copy, from the VP Comm. The same day, the person puts "The short reminder for the WhatsApp group" in the group.
Count the dates back from `settings.deadline`, and check each weekday.

A basket saves itself in the database with the email of its owner, so you know who started and did not finish:

```sql
select email, name, (items->>'total_charged')::numeric as total from public.orders
 where not order_confirmed and jsonb_typeof(items->'articles') = 'array'
   and jsonb_array_length(items->'articles') > 0 order by updated_at desc;
```

Run it again just before the message goes out, because people finish meanwhile. Give the person the addresses, to paste in blind copy.
Those who confirmed and have not paid are in the first block of the list of payments: `students.md`, "The list for the students' group".


## The questions of the group

The FAQ is the last model of `messages.md`. The person publishes and PINS it before the first question arrives. Its answers must say the same as the FAQ of the page: compare them with `select question_en, answer_en from public.faqs where active order by position;`.
Every message about IKEA starts with `[IKEA]`, so that it is easy to find. The contact of the VP Rel'Ent has to be in the group, because the page sends the students there for it.
If the same question comes three times, add it to both FAQs.
