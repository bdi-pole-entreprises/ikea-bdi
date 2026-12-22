-- 05 07 2026: the FAQ (table faqs, read by the site and replacing the embedded fallback)
-- is brought up to date with how the page really works. Two changes requested by Óscar:
--   * Position 1 ("modifier la commande"): it used to speak of "modifier apres avoir paye". It now
--     reflects the real mechanism: you can modify until the cloture OR until you confirm your order
--     by ticking the confirmation box at the end of the process (that box locks the editing).
--   * Position 5 ("remboursement"): the commitment is tied to CONFIRMING the order and to the commande
--     groupee being placed at IKEA (at the cloture), not just to "having paid". It aligns with the
--     confirmation modal (confirm_body).
-- The remaining questions were already consistent; they are not touched.
-- It updates by 'position' (stable since the seed of 04 07 2026). $$...$$ to avoid escaping apostrophes.

update public.faqs set
  question_fr = $$Je peux encore modifier ma commande ?$$,
  question_en = $$Can I still change my order?$$,
  answer_fr   = $$Oui, jusqu'à la clôture, ou jusqu'à ce que tu confirmes ta commande. À la fin du parcours, tu coches la case de confirmation : ta commande devient alors définitive et tu ne peux plus la modifier. Tant que tu n'as pas coché cette case et que la clôture n'est pas passée, tu peux ajouter ou retirer des articles quand tu veux.$$,
  answer_en   = $$Yes, until the deadline, or until you confirm your order. At the end of the process you tick the confirmation box: your order then becomes final and you can no longer change it. As long as you have not ticked that box and the deadline has not passed, you can add or remove items whenever you want.$$
where position = 1;

update public.faqs set
  answer_fr = $$Non. En confirmant ta commande et en faisant le virement, tu t'engages à venir récupérer tes articles. Une fois la commande groupée passée chez IKEA (à la clôture), aucun remboursement n'est possible.$$,
  answer_en = $$No. By confirming your order and making the transfer, you commit to coming to collect your items. Once the bulk order has been placed with IKEA (at the deadline), no refund is possible.$$
where position = 5;
