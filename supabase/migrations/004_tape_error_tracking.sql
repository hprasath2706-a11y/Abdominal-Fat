-- Phase (d+): Server-enforced Tape Verification & Error Tracking for Camera Scans

alter table public.screenings
  add column if not exists tape_waist_cm numeric(5,2)
  check (tape_waist_cm is null or (tape_waist_cm >= 30 and tape_waist_cm <= 250));

-- Helper for team or admin check
create or replace function public.is_team_or_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select coalesce((select role in ('team', 'admin') from public.profiles where id = auth.uid()), false);
$$;

-- Only Team or Admin can update tape_waist_cm; protect all other screening columns
create or replace function public.guard_screening_update()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if auth.uid() is null then
    return new;
  end if;

  if not public.is_team_or_admin() then
    raise exception 'FORBIDDEN: Only Team or Admin can record tape verification.';
  end if;

  -- Prevent tampering with original scan fields during tape verification
  new.id := old.id;
  new.client_uuid := old.client_uuid;
  new.owner_id := old.owner_id;
  new.recorded_by := old.recorded_by;
  new.recorded_by_role := old.recorded_by_role;
  new.whtr := old.whtr;
  new.waist_cm_est := old.waist_cm_est;
  new.band := old.band;
  new.measurement_mode := old.measurement_mode;
  new.created_at := old.created_at;

  return new;
end;
$$;

drop trigger if exists trg_guard_screening_update on public.screenings;
create trigger trg_guard_screening_update
  before update on public.screenings
  for each row execute function public.guard_screening_update();

drop policy if exists "screenings_update_team_or_admin" on public.screenings;
create policy "screenings_update_team_or_admin"
  on public.screenings for update
  using (public.is_team_or_admin())
  with check (public.is_team_or_admin());
