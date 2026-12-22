-- Initial schema of the BDI IKEA purchase.
-- Each person is identified by their email through Supabase Auth; the order is tied to their account.

-- Global closing date (a single row).
create table if not exists public.settings (
  id       boolean primary key default true,
  deadline timestamptz not null,
  constraint settings_singleton check (id)
);

alter table public.settings enable row level security;
drop policy if exists settings_read on public.settings;
create policy settings_read on public.settings for select using (true);

-- Orders: one row per person.
create table if not exists public.orders (
  user_id    uuid primary key references auth.users(id) on delete cascade,
  email      text not null,
  name       text,
  items      jsonb not null default '[]'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.orders enable row level security;

drop policy if exists orders_select_own on public.orders;
create policy orders_select_own on public.orders
  for select using (auth.uid() = user_id);

drop policy if exists orders_insert_own on public.orders;
create policy orders_insert_own on public.orders
  for insert with check (
    auth.uid() = user_id and now() < (select deadline from public.settings where id)
  );

drop policy if exists orders_update_own on public.orders;
create policy orders_update_own on public.orders
  for update using (auth.uid() = user_id)
  with check (
    auth.uid() = user_id and now() < (select deadline from public.settings where id)
  );

create or replace function public.touch_updated_at()
returns trigger as $$
begin new.updated_at = now(); return new; end;
$$ language plpgsql;

drop trigger if exists orders_touch on public.orders;
create trigger orders_touch before update on public.orders
  for each row execute function public.touch_updated_at();

-- Closing date (placeholder, adjust it).
insert into public.settings (id, deadline)
values (true, '2026-07-12 20:00:00+02')
on conflict (id) do update set deadline = excluded.deadline;
