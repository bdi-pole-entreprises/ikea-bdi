-- Fix for the "permission denied" that followed the per-column lock: the PostgREST upsert
-- includes user_id in the SET of the ON CONFLICT, so it needs update permission on
-- that column. It is not a hole: the RLS policy (with check auth.uid() = user_id)
-- still prevents changing it to another value. paid remains not writable by the client.
grant update (user_id) on public.orders to authenticated;
