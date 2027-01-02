-- 02 01 2027: the pickup is on campus, not in the residence. The exact place is announced by email and in the group.
update public.how_steps
   set body_fr = U&'Tout t''attend sur le campus, pendant la semaine d''int\00E9gration.',
       body_en = 'Everything is waiting for you on campus, during integration week.'
 where position = 5;
