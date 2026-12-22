-- A project built only from these files started with a cap of 200 euros and a fee of 10 %, the values
-- of the first migration, and its page said 300 and 5 %. Seen on 22 12 2026 on a new project.
update public.settings set max_per_person = 300, delivery_fee_rate = 0.05;

-- The code has the length that the project sends: 8 digits by default, 6 in the first project.
update public.how_steps
   set body_fr = replace(body_fr, 'Un code à 6 chiffres reçu', 'Un code reçu'),
       body_en = replace(body_en, 'A 6-digit code sent', 'A code sent');
