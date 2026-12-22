-- 04 08 2026: cash_in_safe_at, the second thing the admin page marks.
--
-- WHY IT EXISTS: eight people pay in cash on arrival and are already paid = true, because Oscar
-- decided one by one to count them as confirmed while their money was not in the bank (see
-- CLAUDE.md). So `paid` cannot answer the question that matters on the day the notes change hands:
-- has this person actually handed over the cash, and is it in the BDI safe? Most of them are the
-- Chinese students who had not paid when the ordering period closed.
--
-- THE TWO FLAGS DO NOT OVERLAP AND NEITHER REPLACES THE OTHER. `paid` is the accounting fact that
-- the order counts as settled, decided before the purchase; this column is the physical fact that
-- the money exists in the safe, decided during the distribution. Do not backfill this from `paid`:
-- an empty value here is exactly right for the eight of them until each one actually pays.
--
-- SAME SHAPE AS collected_at (migration 20260804120000), on purpose: no grants at all, so nothing
-- reaches it from the frontend, and the only way in is a security definer function that re-checks
-- is_admin() itself. Read the security notes of that migration before touching this one.

alter table public.orders add column if not exists cash_in_safe_at timestamptz;

create or replace function public.set_cash_in_safe(p_email text, p_in_safe boolean)
returns timestamptz
language plpgsql
security definer
set search_path = public
as $$
declare
  v timestamptz;
begin
  if not public.is_admin() then
    raise exception 'not authorised: only an admin can record a cash payment';
  end if;

  update public.orders
     set cash_in_safe_at = case when p_in_safe then now() else null end
   where lower(email) = lower(p_email)
  returning cash_in_safe_at into v;

  if not found then
    raise exception 'no order found for %', p_email;
  end if;

  return v;
end;
$$;

revoke all on function public.set_cash_in_safe(text, boolean) from public;
grant execute on function public.set_cash_in_safe(text, boolean) to authenticated;
