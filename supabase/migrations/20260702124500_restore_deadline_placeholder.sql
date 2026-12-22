-- Restores the placeholder of the closing date (a manual test had left it in the past,
-- which closed the shop). It is still a placeholder: set the real date before the launch.
update public.settings set deadline = '2026-07-12 20:00:00+02' where id;
