-- The admin page reads and marks the archived cycles (20 09 2026, Óscar's request).
--
-- READING. `orders_archive` was created hours earlier with RLS on and NOT A SINGLE POLICY, read
-- from the dashboard only. This supersedes that: it gets ONE policy, the twin of
-- `orders_select_admin` on `orders`, so the admin page can show a closed cycle. Select is granted
-- to `authenticated` alone: `anon` still gets permission denied, and a signed-in student gets zero
-- rows, because the policy is the only one and it asks `is_admin()`.
--
-- WRITING. Still no grant: the three marks keep going through their security definer functions.
-- Each gains `p_cycle text default null`. Null is the current cycle, table `orders`, exactly as
-- before. A value is that cycle in `orders_archive`, where the email alone is NOT a key: the same
-- person can hold one row per cycle, so the cycle has to come with it.
--
-- THE OLD SIGNATURES ARE DROPPED, not left beside the new ones: with a defaulted parameter a call
-- without `p_cycle` would match both and PostgREST would refuse it as ambiguous. A page that does
-- not send `p_cycle` (the one published before this change) keeps working against the new ones.

grant select on public.orders_archive to authenticated;

drop policy if exists orders_archive_select_admin on public.orders_archive;
create policy orders_archive_select_admin on public.orders_archive
  for select using (public.is_admin());


drop function if exists public.set_collected(text, boolean);
create or replace function public.set_collected(p_email text, p_collected boolean, p_cycle text default null)
returns timestamptz
language plpgsql
security definer
set search_path = public
as $$
declare
  v timestamptz;
begin
  if not public.is_admin() then
    raise exception 'not authorised: only an admin can mark a pickup';
  end if;

  if p_cycle is null then
    update public.orders
       set collected_at = case when p_collected then now() else null end
     where lower(email) = lower(p_email)
    returning collected_at into v;
  else
    update public.orders_archive
       set collected_at = case when p_collected then now() else null end
     where cycle = p_cycle and lower(email) = lower(p_email)
    returning collected_at into v;
  end if;

  if not found then
    raise exception 'no order found for %', p_email;
  end if;

  return v;
end;
$$;

revoke all on function public.set_collected(text, boolean, text) from public;
grant execute on function public.set_collected(text, boolean, text) to authenticated;


drop function if exists public.set_cash_in_safe(text, boolean);
create or replace function public.set_cash_in_safe(p_email text, p_in_safe boolean, p_cycle text default null)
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

  if p_cycle is null then
    update public.orders
       set cash_in_safe_at = case when p_in_safe then now() else null end
     where lower(email) = lower(p_email)
    returning cash_in_safe_at into v;
  else
    update public.orders_archive
       set cash_in_safe_at = case when p_in_safe then now() else null end
     where cycle = p_cycle and lower(email) = lower(p_email)
    returning cash_in_safe_at into v;
  end if;

  if not found then
    raise exception 'no order found for %', p_email;
  end if;

  return v;
end;
$$;

revoke all on function public.set_cash_in_safe(text, boolean, text) from public;
grant execute on function public.set_cash_in_safe(text, boolean, text) to authenticated;


drop function if exists public.set_item_issue(text, text, boolean);
create or replace function public.set_item_issue(p_email text, p_product_id text, p_flag boolean, p_cycle text default null)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v jsonb;
begin
  if not public.is_admin() then
    raise exception 'not authorised: only an admin can flag a product line';
  end if;

  if p_cycle is null then
    update public.orders
       set issue_ids = case when p_flag
                            then (issue_ids - p_product_id) || jsonb_build_array(p_product_id)
                            else  issue_ids - p_product_id
                       end
     where lower(email) = lower(p_email)
    returning issue_ids into v;
  else
    update public.orders_archive
       set issue_ids = case when p_flag
                            then (issue_ids - p_product_id) || jsonb_build_array(p_product_id)
                            else  issue_ids - p_product_id
                       end
     where cycle = p_cycle and lower(email) = lower(p_email)
    returning issue_ids into v;
  end if;

  if not found then
    raise exception 'no order found for %', p_email;
  end if;

  return v;
end;
$$;

revoke all on function public.set_item_issue(text, text, boolean, text) from public;
grant execute on function public.set_item_issue(text, text, boolean, text) to authenticated;
