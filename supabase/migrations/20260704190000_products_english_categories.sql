-- 04 07 2026: categories in English and updated_at as the last column.
-- It goes in a new migration (190000) because 180000 is already applied on the remote and the CLI
-- identifies migrations by their version number, not by their content.
-- The site does NOT read the category column from the DB (it uses the 'cat' embedded in index.html), so
-- translating it here does not affect the site; it is only for the Table Editor.

-- Categories in English.
update public.products set category = 'bedroom'     where category = 'dormitorio';
update public.products set category = 'lighting'    where category = 'iluminacion';
update public.products set category = 'living-room' where category = 'salon';
update public.products set category = 'bathroom'    where category = 'bano';
update public.products set category = 'kitchen'     where category = 'cocina';

-- Move updated_at to the end of the table. Postgres cannot reorder columns, but dropping
-- and recreating the column appends it at the end (after ikea_url).
-- The products_touch trigger keeps working: it references updated_at by name.
alter table public.products drop column updated_at;
alter table public.products add column updated_at timestamptz not null default now();
