-- Trip Autopilot v1 seed data
-- Usage:
-- 1) Create/sign in as your test user at least once (so auth.users row exists)
-- 2) Replace __USER_ID__ below with the UUID from Supabase Auth -> Users
-- 3) Run this in Supabase SQL Editor

do $$
declare
  v_user_id uuid := 'f575ccef-d1a3-446c-b5ce-12756506bf7d';
  v_trip_id uuid;
  d0 timestamptz := date_trunc('day', now());
  d1 timestamptz := date_trunc('day', now()) + interval '1 day';
  d2 timestamptz := date_trunc('day', now()) + interval '2 day';
  d3 timestamptz := date_trunc('day', now()) + interval '3 day';
begin
  if v_user_id::text = '__USER_ID__' then
    raise exception 'Replace __USER_ID__ with your Supabase auth user UUID before running.';
  end if;

  -- Trip
  insert into public.trips (owner_id, name, start_date, end_date, timezone)
  values (v_user_id, 'Lisbon · 5 days', current_date, current_date + 4, 'Europe/Lisbon')
  returning id into v_trip_id;

  -- Ensure membership (trigger should do this, but keep it explicit)
  insert into public.trip_members (trip_id, user_id, role)
  values (v_trip_id, v_user_id, 'owner')
  on conflict (trip_id, user_id) do nothing;

  -- A few itinerary items (mocked to match the UI)
  insert into public.itinerary_items
    (trip_id, kind, start_time, end_time, title, subtitle, lat, lng, sort_key, metadata)
  values
    (
      v_trip_id,
      'booking',
      d0 + interval '10 hours 30 minutes',
      d0 + interval '12 hours',
      'Jerónimos Monastery tour',
      'Skip-the-line · Guided',
      38.6977,
      -9.2062,
      10,
      '{"ui":{"badge":"HAPPENING NOW","icon":"camera"}}'::jsonb
    ),
    (
      v_trip_id,
      'buffer',
      d0 + interval '12 hours',
      d0 + interval '12 hours 22 minutes',
      'Travel',
      '22 min travel',
      null,
      null,
      20,
      '{"minutes":22}'::jsonb
    ),
    (
      v_trip_id,
      'booking',
      d0 + interval '13 hours',
      d0 + interval '14 hours 15 minutes',
      'Lunch · Time Out Market',
      'No reservation — busy 12:30–14:00',
      38.7079,
      -9.1455,
      30,
      '{"ui":{"badge":"UP NEXT","icon":"restaurant"}}'::jsonb
    ),
    (
      v_trip_id,
      'gap_suggestion',
      d0 + interval '14 hours 15 minutes',
      d0 + interval '16 hours 30 minutes',
      'Free time near Cais do Sodré',
      '2h 15m · 3 ideas nearby',
      38.7054,
      -9.1449,
      40,
      '{"gapMinutes":135,"ideasNearby":3}'::jsonb
    ),
    (
      v_trip_id,
      'buffer',
      d0 + interval '18 hours 48 minutes',
      d0 + interval '19 hours',
      'Travel',
      '12 min travel',
      null,
      null,
      50,
      '{"minutes":12}'::jsonb
    ),
    (
      v_trip_id,
      'booking',
      d0 + interval '19 hours',
      d0 + interval '22 hours',
      'Fado evening at Tasca do Chico',
      'Doors 19:30 · Show 20:00',
      38.7113,
      -9.1447,
      60,
      '{"ui":{"icon":"music"}}'::jsonb
    ),

    -- Upcoming days (drives the Coming up section)
    (
      v_trip_id,
      'booking',
      d1 + interval '8 hours 45 minutes',
      d1 + interval '9 hours 30 minutes',
      'Train · Rossio → Sintra',
      null,
      38.7149,
      -9.1399,
      110,
      '{}'::jsonb
    ),
    (
      v_trip_id,
      'booking',
      d1 + interval '10 hours',
      d1 + interval '12 hours',
      'Pena Palace',
      null,
      38.7876,
      -9.3903,
      120,
      '{}'::jsonb
    ),
    (
      v_trip_id,
      'booking',
      d1 + interval '13 hours 30 minutes',
      d1 + interval '14 hours 30 minutes',
      'Lunch in Sintra village',
      null,
      38.7972,
      -9.3900,
      130,
      '{}'::jsonb
    ),
    (
      v_trip_id,
      'booking',
      d1 + interval '15 hours',
      d1 + interval '17 hours',
      'Quinta da Regaleira',
      null,
      38.7979,
      -9.3908,
      140,
      '{}'::jsonb
    ),
    (
      v_trip_id,
      'booking',
      d2 + interval '9 hours 30 minutes',
      d2 + interval '11 hours',
      'São Jorge Castle',
      null,
      38.7139,
      -9.1335,
      210,
      '{}'::jsonb
    ),
    (
      v_trip_id,
      'booking',
      d2 + interval '11 hours 30 minutes',
      d2 + interval '12 hours 30 minutes',
      'Walk Alfama lanes',
      null,
      38.7110,
      -9.1300,
      220,
      '{}'::jsonb
    ),
    (
      v_trip_id,
      'booking',
      d2 + interval '20 hours',
      d2 + interval '21 hours 30 minutes',
      'Dinner · Cervejaria Ramiro',
      null,
      38.7224,
      -9.1366,
      230,
      '{}'::jsonb
    ),
    (
      v_trip_id,
      'booking',
      d3 + interval '11 hours',
      d3 + interval '12 hours',
      'Check out · Hotel Lumen',
      null,
      38.7340,
      -9.1446,
      310,
      '{}'::jsonb
    ),
    (
      v_trip_id,
      'booking',
      d3 + interval '13 hours',
      d3 + interval '15 hours 45 minutes',
      'Alfa Pendular to Porto',
      null,
      38.7306,
      -9.1459,
      320,
      '{}'::jsonb
    ),
    (
      v_trip_id,
      'booking',
      d3 + interval '16 hours 30 minutes',
      d3 + interval '17 hours 15 minutes',
      'Check in · Torel 1884',
      null,
      41.1435,
      -8.6109,
      330,
      '{}'::jsonb
    );

  raise notice 'Seeded trip % for user %', v_trip_id, v_user_id;
end $$;

