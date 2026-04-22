-- Trip Autopilot v1 schema
-- Apply in Supabase SQL editor (or via migrations later).

-- Extensions
create extension if not exists pgcrypto;

-- Profiles (optional, handy for display name)
create table if not exists public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  display_name text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- Trips
create table if not exists public.trips (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references auth.users (id) on delete cascade,
  name text not null,
  start_date date,
  end_date date,
  timezone text not null default 'UTC',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists trips_owner_id_idx on public.trips(owner_id);

-- Trip members (for sharing/collab later; v1 can be owner-only but this keeps it flexible)
do $$ begin
  create type public.trip_member_role as enum ('owner', 'editor', 'viewer');
exception
  when duplicate_object then null;
end $$;

create table if not exists public.trip_members (
  trip_id uuid not null references public.trips (id) on delete cascade,
  user_id uuid not null references auth.users (id) on delete cascade,
  role public.trip_member_role not null default 'owner',
  created_at timestamptz not null default now(),
  primary key (trip_id, user_id)
);

create index if not exists trip_members_user_id_idx on public.trip_members(user_id);

-- Raw inbox items (paste/email content). We store raw_text; raw_html reserved for v2 inbound email.
do $$ begin
  create type public.inbox_source as enum ('paste', 'eml', 'forward_email_v2');
exception
  when duplicate_object then null;
end $$;

do $$ begin
  create type public.inbox_status as enum ('new', 'parsed', 'failed');
exception
  when duplicate_object then null;
end $$;

create table if not exists public.inbox_items (
  id uuid primary key default gen_random_uuid(),
  trip_id uuid not null references public.trips (id) on delete cascade,
  user_id uuid not null references auth.users (id) on delete cascade,
  source public.inbox_source not null default 'paste',
  raw_text text not null,
  raw_html text,
  received_at timestamptz not null default now(),
  status public.inbox_status not null default 'new',
  error text
);

create index if not exists inbox_items_trip_id_received_at_idx on public.inbox_items(trip_id, received_at desc);

-- Bookings (normalized facts extracted from inbox_items)
do $$ begin
  create type public.booking_type as enum ('flight', 'lodging', 'event', 'transport', 'reservation', 'other');
exception
  when duplicate_object then null;
end $$;

create table if not exists public.bookings (
  id uuid primary key default gen_random_uuid(),
  trip_id uuid not null references public.trips (id) on delete cascade,
  type public.booking_type not null default 'other',
  title text not null,
  start_time timestamptz,
  end_time timestamptz,
  location_name text,
  location_lat double precision,
  location_lng double precision,
  address text,
  provider text,
  confirmation_code text,
  source_inbox_item_id uuid references public.inbox_items (id) on delete set null,
  confidence numeric not null default 0.5,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists bookings_trip_id_start_time_idx on public.bookings(trip_id, start_time);

-- Itinerary items (what the UI consumes)
do $$ begin
  create type public.itinerary_kind as enum ('booking', 'buffer', 'gap_suggestion');
exception
  when duplicate_object then null;
end $$;

create table if not exists public.itinerary_items (
  id uuid primary key default gen_random_uuid(),
  trip_id uuid not null references public.trips (id) on delete cascade,
  kind public.itinerary_kind not null default 'booking',
  start_time timestamptz,
  end_time timestamptz,
  title text not null,
  subtitle text,
  lat double precision,
  lng double precision,
  source_booking_id uuid references public.bookings (id) on delete set null,
  sort_key integer not null default 0,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create index if not exists itinerary_items_trip_id_start_time_idx on public.itinerary_items(trip_id, start_time);

-- Share links (token-gated read-only access through backend)
create table if not exists public.share_links (
  id uuid primary key default gen_random_uuid(),
  trip_id uuid not null references public.trips (id) on delete cascade,
  token text not null unique,
  permission text not null default 'view',
  expires_at timestamptz,
  created_at timestamptz not null default now()
);

create index if not exists share_links_trip_id_idx on public.share_links(trip_id);

-- -----------------------------------------------------------------------------
-- RLS
-- -----------------------------------------------------------------------------
alter table public.profiles enable row level security;
alter table public.trips enable row level security;
alter table public.trip_members enable row level security;
alter table public.inbox_items enable row level security;
alter table public.bookings enable row level security;
alter table public.itinerary_items enable row level security;
alter table public.share_links enable row level security;

-- Helper: membership check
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

-- Profiles
create policy "profiles_select_own"
on public.profiles for select
using (id = auth.uid());

create policy "profiles_upsert_own"
on public.profiles for insert
with check (id = auth.uid());

create policy "profiles_update_own"
on public.profiles for update
using (id = auth.uid())
with check (id = auth.uid());

-- Trips: owner can read/write; members can read
create policy "trips_select_member"
on public.trips for select
using (public.is_trip_member(id) or owner_id = auth.uid());

create policy "trips_insert_owner"
on public.trips for insert
with check (owner_id = auth.uid());

create policy "trips_update_owner"
on public.trips for update
using (owner_id = auth.uid())
with check (owner_id = auth.uid());

create policy "trips_delete_owner"
on public.trips for delete
using (owner_id = auth.uid());

-- Trip members
create policy "trip_members_select_member"
on public.trip_members for select
using (
  user_id = auth.uid()
  or exists (
    select 1 from public.trips t
    where t.id = trip_id and t.owner_id = auth.uid()
  )
);

create policy "trip_members_insert_owner"
on public.trip_members for insert
with check (
  exists (
    select 1 from public.trips t
    where t.id = trip_id and t.owner_id = auth.uid()
  )
);

create policy "trip_members_update_owner"
on public.trip_members for update
using (
  exists (
    select 1 from public.trips t
    where t.id = trip_id and t.owner_id = auth.uid()
  )
)
with check (
  exists (
    select 1 from public.trips t
    where t.id = trip_id and t.owner_id = auth.uid()
  )
);

create policy "trip_members_delete_owner"
on public.trip_members for delete
using (
  exists (
    select 1 from public.trips t
    where t.id = trip_id and t.owner_id = auth.uid()
  )
);

-- Inbox items (members can read/write their trip's items; users can only insert as themselves)
create policy "inbox_items_select_member"
on public.inbox_items for select
using (public.is_trip_member(trip_id));

create policy "inbox_items_insert_member"
on public.inbox_items for insert
with check (public.is_trip_member(trip_id) and user_id = auth.uid());

create policy "inbox_items_update_member"
on public.inbox_items for update
using (public.is_trip_member(trip_id))
with check (public.is_trip_member(trip_id));

-- Bookings / itinerary / share_links:
-- v1: restrict direct client writes; backend uses service role and bypasses RLS.
create policy "bookings_select_member"
on public.bookings for select
using (public.is_trip_member(trip_id));

create policy "itinerary_select_member"
on public.itinerary_items for select
using (public.is_trip_member(trip_id));

create policy "share_links_select_owner"
on public.share_links for select
using (
  exists (
    select 1 from public.trips t
    where t.id = trip_id and t.owner_id = auth.uid()
  )
);

-- -----------------------------------------------------------------------------
-- Convenience trigger: when a trip is created, ensure creator is in trip_members.
-- (Client can also insert explicitly; this just makes it foolproof.)
-- -----------------------------------------------------------------------------
create or replace function public.add_owner_to_trip_members()
returns trigger
language plpgsql
security definer
as $$
begin
  insert into public.trip_members(trip_id, user_id, role)
  values (new.id, new.owner_id, 'owner')
  on conflict (trip_id, user_id) do nothing;
  return new;
end;
$$;

drop trigger if exists trips_add_owner_member on public.trips;
create trigger trips_add_owner_member
after insert on public.trips
for each row execute function public.add_owner_to_trip_members();

