-- 006_audit_logs.sql
-- Audit log for tracking who edited or deleted screening records, and when.
-- Safe to run on existing databases without deleting any data.

create table if not exists public.screening_audit_logs (
  id uuid primary key default gen_random_uuid(),
  screening_id uuid not null,
  action text not null check (action in ('update', 'delete')),
  actor_id uuid references auth.users(id) on delete set null,
  actor_email text,
  old_data jsonb,
  new_data jsonb,
  created_at timestamptz not null default now()
);

alter table public.screening_audit_logs enable row level security;

drop policy if exists "audit_logs_select_admin" on public.screening_audit_logs;
create policy "audit_logs_select_admin"
  on public.screening_audit_logs
  for select
  using (public.is_admin());

create or replace function public.log_screening_mutation()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_actor_id uuid := auth.uid();
  v_actor_email text;
begin
  if v_actor_id is not null then
    select email into v_actor_email from public.profiles where id = v_actor_id;
  end if;
  if v_actor_email is null then
    v_actor_email := coalesce(auth.jwt() ->> 'email', 'system');
  end if;

  if (tg_op = 'UPDATE') then
    insert into public.screening_audit_logs (
      screening_id, action, actor_id, actor_email, old_data, new_data
    ) values (
      old.id, 'update', v_actor_id, v_actor_email, to_jsonb(old), to_jsonb(new)
    );
    return new;
  elsif (tg_op = 'DELETE') then
    insert into public.screening_audit_logs (
      screening_id, action, actor_id, actor_email, old_data, new_data
    ) values (
      old.id, 'delete', v_actor_id, v_actor_email, to_jsonb(old), null
    );
    return old;
  end if;
  return null;
end;
$$;

drop trigger if exists trg_audit_screenings on public.screenings;
create trigger trg_audit_screenings
  after update or delete on public.screenings
  for each row execute function public.log_screening_mutation();
