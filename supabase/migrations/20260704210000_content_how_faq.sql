-- "Comment ça marche" (how_steps) and FAQ (faqs), editable from Supabase like products/settings.
-- The site reads them on load and replaces the embedded content (fallback). Editing = one UPDATE/INSERT
-- in the Table Editor: change a question, an answer, a step, hide one with active=false or add
-- new rows. The order comes from 'position'. The site substitutes {MAX} and {RATE} when rendering, so the FAQ
-- about the frais de livraison always follows the real taux from settings.

create table if not exists public.how_steps (
  id       bigint generated always as identity primary key,
  position int  not null,
  title_fr text,
  title_en text,
  body_fr  text,
  body_en  text,
  active   boolean not null default true
);

create table if not exists public.faqs (
  id          bigint generated always as identity primary key,
  position    int  not null,
  question_fr text,
  question_en text,
  answer_fr   text,
  answer_en   text,
  active      boolean not null default true
);

alter table public.how_steps enable row level security;
alter table public.faqs      enable row level security;

drop policy if exists how_steps_read on public.how_steps;
create policy how_steps_read on public.how_steps for select using (true);
drop policy if exists faqs_read on public.faqs;
create policy faqs_read on public.faqs for select using (true);

-- Public: read only. Editing is done from the dashboard / service_role.
grant select on public.how_steps to anon, authenticated;
grant select on public.faqs      to anon, authenticated;

-- Seed (current content + the new FAQ about the frais de livraison at position 3).
-- Re-runnable: it empties and reinserts. Dollar-quoting ($$...$$) is used to avoid escaping apostrophes.
truncate public.how_steps;
insert into public.how_steps (position, title_fr, title_en, body_fr, body_en) values
 (1, $$Compose ton panier$$, $$Build your basket$$, $$Choisis tes articles avant la clôture. Tu peux modifier ta commande à tout moment jusqu'à cette date.$$, $$Pick your items before the deadline. You can edit your order at any time until then.$$),
 (2, $$Confirme avec ton e-mail$$, $$Confirm with your email$$, $$Un code à 6 chiffres reçu par e-mail, puis tes infos (chambre, téléphone). Ta commande s'enregistre toute seule.$$, $$A 6-digit code sent by email, then your details (room, phone). Your order saves itself.$$),
 (3, $$Fais le virement$$, $$Make the bank transfer$$, $$Le montant total au BDI, avec la référence indiquée sur la page. Sans virement reçu, pas de commande.$$, $$The total amount to the BDI, with the reference shown on the page. No transfer received, no order.$$),
 (4, $$On commande pour toi$$, $$We order for you$$, $$Virement reçu ? Le BDI inclut tes articles dans la commande groupée IKEA.$$, $$Transfer received? The BDI includes your items in the bulk IKEA order.$$),
 (5, $$Récupère à ton arrivée$$, $$Collect on arrival$$, $$Tout t'attend à Césal, dans ta résidence.$$, $$Everything is waiting at Césal, in your residence.$$);

truncate public.faqs;
insert into public.faqs (position, question_fr, question_en, answer_fr, answer_en) values
 (1, $$Je peux modifier ma commande après avoir payé ?$$, $$Can I edit my order after paying?$$, $$Oui, jusqu'à la clôture. Si ton total change après ton virement, la différence se règle à la remise.$$, $$Yes, until the deadline. If your total changes after your transfer, the difference is settled at pickup.$$),
 (2, $$Jusqu'à quand dois-je faire le virement ?$$, $$When do I need to make the transfer by?$$, $$Avant la clôture. Sans virement reçu, tes articles ne partent pas dans la commande groupée.$$, $$Before the deadline. If your transfer is not received, your items do not go in the bulk order.$$),
 (3, $$Y a-t-il des frais de livraison ?$$, $$Is there a delivery fee?$$, $$Oui. On ajoute {RATE} % au sous-total de ta commande. Ça couvre le transport des articles depuis IKEA jusqu'à CentraleSupélec (le camion de livraison), pour que tout t'attende sur le campus. Le montant exact apparaît dans ton panier.$$, $$Yes. We add {RATE}% to your order subtotal. It covers bringing the items from IKEA to CentraleSupélec (the delivery truck), so everything is waiting for you on campus. The exact amount is shown in your cart.$$),
 (4, $$J'arrive après la distribution, je perds ma commande ?$$, $$I arrive after the distribution, do I lose my order?$$, $$Non. On garde tes articles et on convient d'un moment pour te les remettre via le groupe WhatsApp.$$, $$No. We keep your items and arrange a time to hand them over through the WhatsApp group.$$),
 (5, $$Je change d'avis, je peux être remboursé ?$$, $$I changed my mind, can I get a refund?$$, $$Non. Une fois le paiement effectué, on considère que tu veux tes articles et qu'aucun remboursement ne sera nécessaire.$$, $$No. Once the payment is made, we assume you want your items and that no refund will be needed.$$),
 (6, $$Et si un article est en rupture chez IKEA ?$$, $$What if an item is out of stock at IKEA?$$, $$Il est retiré de ta commande et son montant te sera remboursé ou déduit à la remise.$$, $$It is removed from your order and its amount is refunded or deducted at pickup.$$),
 (7, $$Quand et où je récupère ma commande ?$$, $$When and where do I collect my order?$$, $$Pendant la semaine d'intégration, sur un créneau dédié sur le campus. La date, l'heure et la salle exactes sont annoncées par e-mail et dans le groupe WhatsApp.$$, $$During Integration Week, at a dedicated slot on campus. The exact date, time and room are announced by email and in the WhatsApp group.$$),
 (8, $$J'arrive avant la semaine d'intégration, je peux avoir mes affaires en avance ?$$, $$I arrive before Integration Week, can I get my items early?$$, $$Non, il n'y a pas de remise anticipée. L'essentiel (draps, serviettes) est distribué en premier, dès le début de la semaine.$$, $$No, there is no early handover. Essentials (sheets, towels) are distributed first, right at the start of the week.$$),
 (9, $$Je rate le créneau de distribution ?$$, $$What if I miss the distribution slot?$$, $$Pas de panique : on garde tes articles et on convient d'une remise individuelle via le groupe WhatsApp.$$, $$No stress: we keep your items and arrange an individual handover through the WhatsApp group.$$),
 (10, $$Je peux commander un article qui n'est pas dans le catalogue ?$$, $$Can I order something that is not in the catalogue?$$, $$Non. Le catalogue est volontairement limité à l'essentiel pour que la commande groupée reste gérable. Il n'y aura pas d'exceptions.$$, $$No. The catalogue is deliberately limited to the essentials so the bulk order stays manageable. There will be no exceptions.$$),
 (11, $$Je peux payer en espèces ou par carte à la remise ?$$, $$Can I pay in cash or by card at pickup?$$, $$Non. Le paiement se fait par virement avant la clôture : sans virement reçu, ta commande n'est pas passée.$$, $$No. Payment is by bank transfer before the deadline: no transfer received, no order placed.$$),
 (12, $$Y a-t-il un montant maximum par commande ?$$, $$Is there a maximum amount per order?$$, $$Oui, {MAX} € par personne, pour que la commande groupée reste gérable.$$, $$Yes, {MAX} € per person, to keep the bulk order manageable.$$),
 (13, $$Pourquoi commander via le BDI plutôt que directement chez IKEA ?$$, $$Why order through the BDI rather than directly from IKEA?$$, $$Une seule commande groupée livrée au campus : pas de compte IKEA, pas d'adresse française, pas de créneau de livraison à gérer. Tout t'attend à ton arrivée.$$, $$One single bulk order delivered to campus: no IKEA account, no French address, no delivery slot to manage. Everything is waiting when you arrive.$$);
