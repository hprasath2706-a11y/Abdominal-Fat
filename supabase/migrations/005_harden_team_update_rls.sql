-- Harden Team UPDATE policy: lock all screening columns except tape_waist_cm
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

  -- Lock every column except tape_waist_cm
  new.id := old.id;
  new.client_uuid := old.client_uuid;
  new.owner_id := old.owner_id;
  new.recorded_by := old.recorded_by;
  new.recorded_by_role := old.recorded_by_role;
  new.subject_name := old.subject_name;
  new.age := old.age;
  new.gender := old.gender;
  new.category := old.category;
  new.height_cm := old.height_cm;
  new.weight_kg := old.weight_kg;
  new.bmi := old.bmi;
  new.whtr := old.whtr;
  new.waist_cm_est := old.waist_cm_est;
  new.band := old.band;
  new.measurement_mode := old.measurement_mode;
  new.parent_consent := old.parent_consent;
  new.photo_in_report_consent := old.photo_in_report_consent;
  new.created_at := old.created_at;

  return new;
end;
$$;
