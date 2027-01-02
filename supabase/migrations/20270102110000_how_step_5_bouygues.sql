-- 02 01 2027: the last step names the building, marked as to be confirmed until the school answers.
update public.how_steps
   set body_fr = U&'Tout t''attend au b\00E2timent Bouygues (\00E0 confirmer), pendant la semaine d''int\00E9gration.',
       body_en = 'Everything is waiting for you at the Bouygues building (to be confirmed), during integration week.'
 where position = 5;
