-- Fix recursive RLS stack overflow (schema v1)
-- Run this in Supabase SQL editor if you already applied schema.sql.

-- 1) Update helper function to bypass RLS safely
create or replace function public.is_trip_member(p_trip_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
set row_security = off
as $$
  select exists (
    select 1
    from public.trip_members tm
    where tm.trip_id = p_trip_id
      and tm.user_id = auth.uid()
  );
$$;

-- 2) Replace trip_members select policy to avoid recursion
drop policy if exists "trip_members_select_member" on public.trip_members;
create policy "trip_members_select_member"
on public.trip_members for select
using (
  user_id = auth.uid()
  or exists (
    select 1 from public.trips t
    where t.id = trip_id and t.owner_id = auth.uid()
  )
);

