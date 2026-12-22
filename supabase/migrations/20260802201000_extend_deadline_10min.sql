-- 02 08 2026 20:10 Paris: closing extended by 10 minutes, from 20:10 to 20:20 (Paris).
-- settings.deadline is the value that rules (countdown, catalogue freeze and RLS);
-- the DEADLINE constant of index.html is only the startup fallback and is not touched.
update public.settings set deadline = '2026-08-02 20:20:00+02' where id;
