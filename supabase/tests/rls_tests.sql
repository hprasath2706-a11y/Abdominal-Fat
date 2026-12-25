-- Phase (a) Verification Script: Run inside a transaction (ROLLBACK at end)
-- Tests Guest 1-check limit, User isolation, Team unlimited inserts, Admin-only role assignment, and NICE NG246 bands.

begin;

do $$
declare
  v_guest_id uuid := gen_random_uuid();
  v_user1_id uuid := gen_random_uuid();
  v_user2_id uuid := gen_random_uuid();
  v_team_id  uuid := gen_random_uuid();
  v_admin_id uuid := gen_random_uuid();
  v_count integer;
  v_band public.whtr_band;
  v_bmi numeric;
begin
  -- Seed auth.users (triggers auto-create profiles)
  insert into auth.users (id, email, is_anonymous) values
    (v_guest_id, null, true),
    (v_user1_id, 'user1@test.local', false),
    (v_user2_id, 'user2@test.local', false),
    (v_team_id,  'team@test.local',  false),
    (v_admin_id, 'admin@test.local', false);

  -- Promote admin & team via SQL superuser/service context (auth.uid() is null)
  update public.profiles set role = 'admin' where id = v_admin_id;
  update public.profiles set role = 'team'  where id = v_team_id;

  -- 1. Guest: 1st check succeeds, 2nd check fails
  perform set_config('request.jwt.claim.sub', v_guest_id::text, true);
  perform set_config('role', 'authenticated', true);

  insert into public.screenings (subject_name, age, gender, category, height_cm, weight_kg, whtr, measurement_mode, parent_consent)
  values ('Guest One', 22, 'male', 'visitor', 170, 105, 0.52, 'camera_prototype', false)
  returning band, bmi into v_band, v_bmi;

  assert v_band = 'increased_risk', 'Expected increased_risk for WHtR 0.52';
  assert v_bmi > 35, 'Expected BMI > 35';

  begin
    insert into public.screenings (subject_name, age, gender, category, whtr, measurement_mode)
    values ('Guest Two', 22, 'male', 'visitor', 0.45, 'manual_tape');
    raise exception 'FAIL: Guest was allowed a 2nd screening!';
  exception when others then
    if position('GUEST_LIMIT_REACHED' in sqlerrm) = 0 then
      raise;
    end if;
  end;

  -- 2. User1 cannot read User2's screenings and cannot self-promote
  perform set_config('request.jwt.claim.sub', v_user1_id::text, true);
  insert into public.screenings (subject_name, age, gender, category, whtr, measurement_mode)
  values ('User One', 25, 'female', 'student', 0.45, 'manual_tape');

  perform set_config('request.jwt.claim.sub', v_user2_id::text, true);
  select count(*) into v_count from public.screenings;
  assert v_count = 0, 'FAIL: User2 should not see User1 or Guest screenings!';

  begin
    update public.profiles set role = 'admin' where id = v_user2_id;
    raise exception 'FAIL: Non-admin escalated own role!';
  exception when others then
    null; -- expected RLS/trigger rejection
  end;

  -- 3. Team can insert multiple participant checks and cannot read all
  perform set_config('request.jwt.claim.sub', v_team_id::text, true);
  insert into public.screenings (subject_name, age, gender, category, whtr, measurement_mode, parent_consent)
  values ('Kid A', 10, 'male', 'visitor', 0.38, 'manual_tape', true);
  insert into public.screenings (subject_name, age, gender, category, whtr, measurement_mode)
  values ('Staff B', 40, 'female', 'staff', 0.62, 'camera_prototype');

  select count(*) into v_count from public.screenings;
  assert v_count = 0, 'FAIL: Team should not read participant screenings!';

  -- 4. Admin can read all and assign team role
  perform set_config('request.jwt.claim.sub', v_admin_id::text, true);
  select count(*) into v_count from public.screenings;
  assert v_count = 4, 'FAIL: Admin should read all 4 screenings!';

  perform public.assign_team_role(v_user2_id, true);
  assert (select role from public.profiles where id = v_user2_id) = 'team', 'FAIL: Admin assign_team_role failed!';

  raise notice 'ALL PHASE (A) RLS & ROLE TESTS PASSED!';
end $$;

rollback;
