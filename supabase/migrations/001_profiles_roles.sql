-- Phase (a): Profiles and Server-Enforced Roles
-- Project: "Identify the Abdominal Fat" (MCA & PHS Departments)

create extension if not exists pgcrypto;

do $$ begin
  create type public.app_role as enum ('guest', 'user', 'team', 'admin');
exception
  when duplicate_object then null;
end $$;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  email text,
  role public.app_role not null default 'user',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_profiles_role on public.profiles(role);

-- Helper functions (SECURITY DEFINER with fixed search_path)
create or replace function public.current_user_role()
returns public.app_role
language sql
stable
security definer
set search_path = public
as $$
  select role from public.profiles where id = auth.uid();
$$;

create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select coalesce((select role = 'admin' from public.profiles where id = auth.uid()), false);
$$;

-- Auto-create profile on auth.users insert.
-- Anonymous sign-ins become 'guest'; normal sign-ups become 'user'.
-- Public sign-up can NEVER create 'team' or 'admin'.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  assigned_role public.app_role;
begin
  if coalesce(new.is_anonymous, false) then
    assigned_role := 'guest';
  else
    assigned_role := 'user';
  end if;

  insert into public.profiles (id, email, role)
  values (new.id, new.email, assigned_role)
  on conflict (id) do update
    set email = excluded.email,
        updated_at = now();

  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- When an anonymous guest links email/OTP, upgrade profile from 'guest' to 'user'
create or replace function public.handle_user_upgraded()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if coalesce(old.is_anonymous, false) = true and coalesce(new.is_anonymous, false) = false then
    update public.profiles
    set role = case when role = 'guest' then 'user' else role end,
        email = coalesce(new.email, email),
        updated_at = now()
    where id = new.id;
  elsif new.email is distinct from old.email then
    update public.profiles
    set email = new.email,
        updated_at = now()
    where id = new.id;
  end if;
  return new;
end;
$$;

drop trigger if exists on_auth_user_updated on auth.users;
create trigger on_auth_user_updated
  after update on auth.users
  for each row execute function public.handle_user_upgraded();

-- Prevent non-admin users from escalating their own role
create or replace function public.guard_profile_role_change()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  new.updated_at := now();

  -- Allow direct SQL editor / service_role (auth.uid() is null)
  if auth.uid() is null then
    return new;
  end if;

  if new.role is distinct from old.role then
    if not public.is_admin() then
      raise exception 'FORBIDDEN: Only admins can change user roles.';
    end if;
    if new.role = 'admin' or old.role = 'admin' then
      raise exception 'FORBIDDEN: Admin role cannot be assigned or revoked via client API.';
    end if;
  end if;

  return new;
end;
$$;

drop trigger if exists trg_guard_profile_role on public.profiles;
create trigger trg_guard_profile_role
  before update on public.profiles
  for each row execute function public.guard_profile_role_change();
