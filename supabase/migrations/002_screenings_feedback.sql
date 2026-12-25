-- Phase (a): Screenings & Feedback Tables (NO photo storage)
-- NICE Guideline NG246 WHtR Bands enforced on server

do $$ begin
  create type public.participant_gender as enum ('male', 'female', 'other', 'prefer_not_to_say');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.participant_category as enum ('student', 'staff', 'visitor');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.whtr_band as enum ('below_range', 'healthy', 'increased_risk', 'high_risk');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.measurement_mode as enum ('camera_prototype', 'manual_tape');
exception when duplicate_object then null; end $$;

create table if not exists public.screenings (
  id uuid primary key default gen_random_uuid(),
  client_uuid uuid unique,
  owner_id uuid references auth.users(id) on delete cascade,
  recorded_by uuid not null default auth.uid() references auth.users(id) on delete cascade,
  recorded_by_role public.app_role not null,
  subject_name text not null check (char_length(trim(subject_name)) between 1 and 120),
  age integer not null check (age >= 5 and age <= 120),
  gender public.participant_gender not null,
  category public.participant_category not null,
  height_cm numeric(5,2) check (height_cm is null or (height_cm >= 50 and height_cm <= 260)),
  weight_kg numeric(5,2) check (weight_kg is null or (weight_kg >= 10 and weight_kg <= 350)),
  bmi numeric(5,2),
  whtr numeric(5,3) not null check (whtr > 0 and whtr < 2.5),
  waist_cm_est numeric(5,2),
  band public.whtr_band not null,
  measurement_mode public.measurement_mode not null,
  parent_consent boolean not null default false,
  photo_in_report_consent boolean not null default false,
  created_at timestamptz not null default now(),
  constraint chk_minor_parent_consent check (age >= 18 or parent_consent = true)
);

create index if not exists idx_screenings_owner on public.screenings(owner_id);
create index if not exists idx_screenings_recorded_by on public.screenings(recorded_by);
create index if not exists idx_screenings_created_at on public.screenings(created_at desc);
create index if not exists idx_screenings_band on public.screenings(band);

-- Server-side enforcement:
-- 1. Stamp recorded_by & recorded_by_role
-- 2. Enforce Guest 1-check limit
-- 3. Compute NICE NG246 band, BMI, and estimated waist (if height provided)
create or replace function public.before_insert_screening()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  caller_role public.app_role;
  existing_guest_count integer;
begin
  if auth.uid() is not null then
    caller_role := public.current_user_role();
    if caller_role is null then
      raise exception 'UNAUTHORIZED: Profile not found.';
    end if;

    new.recorded_by := auth.uid();
    new.recorded_by_role := caller_role;

    if caller_role = 'guest' then
      select count(*) into existing_guest_count
      from public.screenings
      where recorded_by = auth.uid();

      if existing_guest_count >= 1 then
        raise exception 'GUEST_LIMIT_REACHED: Guests are limited to 1 check. Please sign up or log in.';
      end if;

      new.owner_id := auth.uid();
    elsif caller_role = 'user' then
      new.owner_id := auth.uid();
    elsif caller_role = 'team' then
      -- Team checks are for participants; keep owner_id null so team doesn't mix into personal history
      new.owner_id := null;
    elsif caller_role = 'admin' then
      new.owner_id := coalesce(new.owner_id, auth.uid());
    end if;
  end if;

  -- NICE Guideline NG246 WHtR classification
  if new.whtr < 0.40 then
    new.band := 'below_range';
  elsif new.whtr < 0.50 then
    new.band := 'healthy';
  elsif new.whtr < 0.60 then
    new.band := 'increased_risk';
  else
    new.band := 'high_risk';
  end if;

  -- Compute BMI if height and weight provided
  if new.height_cm is not null and new.weight_kg is not null then
    new.bmi := round((new.weight_kg / power(new.height_cm / 100.0, 2))::numeric, 2);
  else
    new.bmi := null;
  end if;

  -- Compute estimated waist in cm if height provided and waist_cm_est not supplied
  if new.height_cm is not null and new.waist_cm_est is null then
    new.waist_cm_est := round((new.whtr * new.height_cm)::numeric, 2);
  end if;

  return new;
end;
$$;

drop trigger if exists trg_before_insert_screening on public.screenings;
create trigger trg_before_insert_screening
  before insert on public.screenings
  for each row execute function public.before_insert_screening();

-- Feedback table
create table if not exists public.feedback (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  rating integer not null check (rating between 1 and 5),
  comment text check (comment is null or char_length(comment) <= 1000),
  created_at timestamptz not null default now()
);

create index if not exists idx_feedback_created_at on public.feedback(created_at desc);
