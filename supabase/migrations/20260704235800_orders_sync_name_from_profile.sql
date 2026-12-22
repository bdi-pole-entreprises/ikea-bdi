-- 'name' is a normal column that the site fills in (first_name + last_name) when the profile is saved. It is not
-- generated, because the site writes it and a generated column cannot be written. That is why, when editing
-- 'profile' by hand in the Table Editor, 'name' did not update by itself.
--
-- This trigger keeps 'name' ALWAYS derived from profile.first_name + profile.last_name, on every
-- insert/update, whether it comes from the site or from a manual edit. It is one-way (profile -> name), the same
-- direction as the generated columns phone/room/arrival_date, not a two-way sync.
-- The site is unchanged: even though it still sends 'name' in its upsert, the trigger recomputes it to the same value,
-- so no redeploy is needed.

create or replace function public.orders_sync_name()
returns trigger as $$
begin
  new.name := nullif(btrim(concat_ws(' ', new.profile->>'first_name', new.profile->>'last_name')), '');
  return new;
end;
$$ language plpgsql;

drop trigger if exists orders_sync_name on public.orders;
create trigger orders_sync_name before insert or update on public.orders
  for each row execute function public.orders_sync_name();

-- Recompute 'name' for the rows that already exist. orders_touch is disabled during the operation
-- so as not to refresh the updated_at of every row.
alter table public.orders disable trigger orders_touch;
update public.orders
  set name = nullif(btrim(concat_ws(' ', profile->>'first_name', profile->>'last_name')), '');
alter table public.orders enable trigger orders_touch;
