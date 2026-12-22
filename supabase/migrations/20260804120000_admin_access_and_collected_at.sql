-- 04 08 2026: administrator access to the whole orders table, and collected_at.
--
-- WHY IT EXISTS: who has already collected their IKEA bundle during integration week used to be
-- kept inside the generated HTML report (a <script id="collected"> tag plus localStorage), because
-- Oscar had ruled out a database column. That design works but a browser cannot write to the file
-- it opened, so the marks did not reach a shared copy, two people marking in parallel never saw
-- each other, and nothing of it reached the database. He reversed the decision the same day: the
-- state comes here, and an authenticated admin page reads and writes it live.
--
-- THE SECURITY PRINCIPLE, which governs every line below: the anon key is public and sits inside
-- the HTML, so the ONLY thing separating a stranger from the emails, phones, rooms and observations
-- of 53 people is RLS. Nothing is enforced in the page, because anyone can edit the page or call
-- the API by hand. If you change anything here, re-run the NEGATIVE test: impersonate a student and
-- confirm they still see exactly one row.

-- ---------------------------------------------------------------------------------------------
-- Who is an admin
-- ---------------------------------------------------------------------------------------------
-- One row per person allowed to see the whole purchase. Adding or removing an admin is an INSERT
-- or a DELETE from the dashboard; it takes effect on the next request, with no redeploy and no
-- code change, which is the point of holding this in a table instead of a hardcoded list.
create table if not exists public.admins (
  email    text primary key,
  added_at timestamptz not null default now()
);

-- RLS ON AND NOT A SINGLE POLICY, on purpose. With RLS enabled and no policy, neither anon nor
-- authenticated can read or write one row of this table through the API: the list of admins is not
-- something to expose. is_admin() still reads it because it is security definer, see below.
alter table public.admins enable row level security;

-- ---------------------------------------------------------------------------------------------
-- The check itself
-- ---------------------------------------------------------------------------------------------
-- SECURITY DEFINER so it can read public.admins past that table's own RLS. The email comes from
-- auth.jwt(), which is the token Supabase signed after the person typed the six-digit code sent to
-- that mailbox, so it cannot be forged without Supabase's signing key. anon has no token at all:
-- auth.jwt() is null, the coalesce turns it into '', and nothing matches.
--
-- `set search_path = public` IS NOT DECORATION. Without it, a caller able to put another schema in
-- front of the search path could shadow public.admins with a table of their own and make this
-- function return true for anybody.
create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.admins a
     where lower(a.email) = lower(coalesce(auth.jwt() ->> 'email', ''))
  );
$$;

-- Postgres grants EXECUTE to PUBLIC by default, so the revoke comes first and the grants are
-- explicit. anon needs it because the RLS policy below is evaluated for every role that queries
-- orders, and authenticated needs it both for that and to call it directly by RPC, which is how
-- the admin page asks "am I an admin?" before showing anything.
revoke all on function public.is_admin() from public;
grant execute on function public.is_admin() to anon, authenticated, service_role;

-- ---------------------------------------------------------------------------------------------
-- The column
-- ---------------------------------------------------------------------------------------------
-- NULL means not collected yet; a timestamp is the moment it was handed over. NO GRANTS, the same
-- choice as paid, "Observations" and payment_method: INSERT and UPDATE on orders are granted column
-- by column to authenticated, so leaving this one out is what stops a student from marking their
-- own order as collected. Reading is table-level, so a student can read their own value, which is
-- nothing to hide. Writing goes through set_collected() below.
alter table public.orders add column if not exists collected_at timestamptz;

-- ---------------------------------------------------------------------------------------------
-- What an admin can see
-- ---------------------------------------------------------------------------------------------
-- RLS policies combine with OR, so this ADDS the admin's view without touching orders_select_own,
-- which is what keeps students from reading each other. A student's query still returns their own
-- row and nothing else, because is_admin() is false for them.
drop policy if exists orders_select_admin on public.orders;
create policy orders_select_admin on public.orders
  for select using (public.is_admin());

-- ---------------------------------------------------------------------------------------------
-- What an admin can write
-- ---------------------------------------------------------------------------------------------
-- The only way to change collected_at from the outside. It re-checks is_admin() itself rather than
-- trusting whoever calls it, and it takes an email instead of a user_id because the email is the
-- identity of an order everywhere in this project.
--
-- The orders_touch trigger is deliberately left to fire: this is a single-row update from a real
-- action, which is exactly what that trigger is for. It does mean updated_at is stamped when a
-- pickup is marked; the real pickup time is collected_at, which is what to read.
create or replace function public.set_collected(p_email text, p_collected boolean)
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

  update public.orders
     set collected_at = case when p_collected then now() else null end
   where lower(email) = lower(p_email)
  returning collected_at into v;

  if not found then
    raise exception 'no order found for %', p_email;
  end if;

  return v;
end;
$$;

revoke all on function public.set_collected(text, boolean) from public;
grant execute on function public.set_collected(text, boolean) to authenticated;

-- ---------------------------------------------------------------------------------------------
-- The first admin
-- ---------------------------------------------------------------------------------------------
-- A placeholder: on a new project, put the real addresses in the table (mode `setup` of the skill).
insert into public.admins (email) values ('first.admin@example.com')
on conflict (email) do nothing;
