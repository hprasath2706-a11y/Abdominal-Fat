-- Phase (a): Row Level Security Policies & RPCs

alter table public.profiles enable row level security;
alter table public.screenings enable row level security;
alter table public.feedback enable row level security;

-- ==================== PROFILES RLS ====================
drop policy if exists "profiles_select_own_or_admin" on public.profiles;
create policy "profiles_select_own_or_admin"
  on public.profiles for select
  using (id = auth.uid() or public.is_admin());

drop policy if exists "profiles_update_admin_only" on public.profiles;
create policy "profiles_update_admin_only"
  on public.profiles for update
  using (public.is_admin())
  with check (public.is_admin());

-- ==================== SCREENINGS RLS ====================
-- Users read only their own data; Team can add records; Admins read all.
drop policy if exists "screenings_select_own_or_admin" on public.screenings;
create policy "screenings_select_own_or_admin"
  on public.screenings for select
  using (owner_id = auth.uid() or public.is_admin());

drop policy if exists "screenings_insert_authenticated" on public.screenings;
create policy "screenings_insert_authenticated"
  on public.screenings for insert
  with check (auth.uid() is not null);

drop policy if exists "screenings_delete_own_or_admin" on public.screenings;
create policy "screenings_delete_own_or_admin"
  on public.screenings for delete
  using (owner_id = auth.uid() or public.is_admin());

-- ==================== FEEDBACK RLS ====================
drop policy if exists "feedback_insert_own" on public.feedback;
create policy "feedback_insert_own"
  on public.feedback for insert
  with check (auth.uid() is not null and user_id = auth.uid());

drop policy if exists "feedback_select_own_or_admin" on public.feedback;
create policy "feedback_select_own_or_admin"
  on public.feedback for select
  using (user_id = auth.uid() or public.is_admin());

-- ==================== RPCs ====================
-- Admin-only RPC to assign or revoke the Team role
create or replace function public.assign_team_role(target_user_id uuid, make_team boolean)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if not public.is_admin() then
    raise exception 'FORBIDDEN: Only admins can assign the Team role.';
  end if;

  update public.profiles
  set role = case when make_team then 'team'::public.app_role else 'user'::public.app_role end,
      updated_at = now()
  where id = target_user_id
    and role in ('user', 'team');

  if not found then
    raise exception 'NOT_FOUND_OR_PROTECTED: Target user not found or is not eligible for role change.';
  end if;
end;
$$;

-- Claim a guest screening after signing up/logging into a permanent account
create or replace function public.claim_guest_screening(guest_user_id uuid)
returns integer
language plpgsql
security definer
set search_path = public
as $$
declare
  moved_count integer := 0;
begin
  if auth.uid() is null then
    raise exception 'UNAUTHORIZED';
  end if;

  if public.current_user_role() = 'guest' then
    raise exception 'FORBIDDEN: Complete sign-up before claiming guest results.';
  end if;

  -- Only allow claiming if the source user is actually a guest
  if exists (select 1 from public.profiles where id = guest_user_id and role = 'guest') then
    update public.screenings
    set owner_id = auth.uid(),
        recorded_by = auth.uid(),
        recorded_by_role = public.current_user_role()
    where owner_id = guest_user_id
      and recorded_by = guest_user_id;

    get diagnostics moved_count = row_count;
  end if;

  return moved_count;
end;
$$;

-- Projector View anonymous aggregate stats with small-group suppression (min_group_size = 5)
create or replace function public.get_projector_stats(min_group_size integer default 5)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  total_count integer;
  avg_whtr numeric;
  pct_at_risk numeric;
  band_counts jsonb;
  category_counts jsonb;
begin
  if not public.is_admin() then
    raise exception 'FORBIDDEN: Admin access required for Projector View.';
  end if;

  select
    count(*),
    round(avg(whtr)::numeric, 3),
    round((count(*) filter (where whtr >= 0.50)::numeric / nullif(count(*), 0)) * 100, 1)
  into total_count, avg_whtr, pct_at_risk
  from public.screenings;

  select coalesce(jsonb_object_agg(band::text, case when cnt >= min_group_size then cnt else null end), '{}'::jsonb)
  into band_counts
  from (select band, count(*) as cnt from public.screenings group by band) b;

  select coalesce(jsonb_object_agg(category::text, case when cnt >= min_group_size then cnt else null end), '{}'::jsonb)
  into category_counts
  from (select category, count(*) as cnt from public.screenings group by category) c;

  return jsonb_build_object(
    'total_screenings', total_count,
    'average_whtr', avg_whtr,
    'pct_at_or_above_050', pct_at_risk,
    'min_group_size', min_group_size,
    'bands', band_counts,
    'categories', category_counts
  );
end;
$$;
