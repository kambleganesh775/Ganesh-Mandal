-- ============================================================================
-- Gopal Krishna Nagar Rahivasi Mandal (गोपाळ कृष्ण नगर रहिवासी मंडळ)
-- User Approval & Granular Permissions Migration
--
-- Run this file in the Supabase SQL Editor AFTER schema.sql and rls_policies.sql.
-- ============================================================================

-- 1. Extend profiles table with approval & granular permissions columns
alter table public.profiles
  add column if not exists email text not null default '',
  add column if not exists approval_status text not null default 'pending',
  add column if not exists permissions jsonb not null default '{}'::jsonb,
  add column if not exists approved_by uuid references auth.users (id) on delete set null,
  add column if not exists approved_at timestamptz;

-- Allow the 4 recommended roles
alter table public.profiles drop constraint if exists profiles_role_check;
alter table public.profiles add constraint profiles_role_check
  check (role in ('admin', 'treasurer', 'collector', 'member'));

alter table public.profiles drop constraint if exists profiles_approval_status_check;
alter table public.profiles add constraint profiles_approval_status_check
  check (approval_status in ('pending', 'approved', 'rejected'));

-- Backfill email from auth.users for existing accounts
update public.profiles p
set email = coalesce(u.email, '')
from auth.users u
where p.id = u.id and (p.email is null or p.email = '');

-- Update handle_new_user() trigger so every new signup starts as 'pending' member
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer set search_path = public
as $$
begin
  insert into public.profiles (id, email, full_name, phone, role, approval_status, permissions)
  values (
    new.id,
    coalesce(new.email, ''),
    coalesce(new.raw_user_meta_data ->> 'full_name', ''),
    coalesce(new.raw_user_meta_data ->> 'phone', ''),
    'member',
    'pending',
    '{"can_view_dashboard": true}'::jsonb
  )
  on conflict (id) do update
  set email = excluded.email;
  return new;
end;
$$;

-- Bootstrap existing Admin account so you NEVER get locked out!
update public.profiles
set
  role = 'admin',
  approval_status = 'approved',
  approved_at = timezone('utc'::text, now()),
  permissions = jsonb_build_object(
    'can_view_dashboard', true,
    'can_manage_contributors', true,
    'can_record_payments', true,
    'can_delete_records', true,
    'can_view_receipts', true,
    'can_manage_expenses', true,
    'can_view_reports', true,
    'can_manage_budgets', true,
    'can_manage_operations', true,
    'can_manage_settings', true,
    'can_manage_users', true
  )
where lower(email) = 'kambleganesh775@gmail.com';

-- 2. Security Definer Helper Functions
create or replace function public.is_approved_user()
returns boolean
language sql
stable
security definer set search_path = public
as $$
  select exists (
    select 1 from public.profiles
    where id = auth.uid() and approval_status = 'approved'
  );
$$;

create or replace function public.is_admin()
returns boolean
language sql
stable
security definer set search_path = public
as $$
  select exists (
    select 1 from public.profiles
    where id = auth.uid() and approval_status = 'approved' and role = 'admin'
  );
$$;

create or replace function public.has_permission(p_key text)
returns boolean
language sql
stable
security definer set search_path = public
as $$
  select exists (
    select 1 from public.profiles
    where id = auth.uid()
      and approval_status = 'approved'
      and (role = 'admin' or coalesce((permissions ->> p_key)::boolean, false) = true)
  );
$$;

grant execute on function public.is_approved_user() to authenticated;
grant execute on function public.is_admin() to authenticated;
grant execute on function public.has_permission(text) to authenticated;

-- 3. Prevent non-admins from escalating their own role/approval/permissions
create or replace function public.prevent_self_escalation()
returns trigger
language plpgsql
security definer set search_path = public
as $$
begin
  if auth.uid() is not null and not public.is_admin() then
    if new.role is distinct from old.role
       or new.approval_status is distinct from old.approval_status
       or new.permissions is distinct from old.permissions then
      raise exception 'Only an admin can change roles, approval status, or permissions.';
    end if;
  end if;
  return new;
end;
$$;

drop trigger if exists trg_profiles_prevent_escalation on public.profiles;
create trigger trg_profiles_prevent_escalation
  before update on public.profiles
  for each row execute function public.prevent_self_escalation();

-- 4. Update Profiles RLS Policies (users see own, admins see & manage all)
drop policy if exists "profiles_select_own" on public.profiles;
drop policy if exists "profiles_select_policy" on public.profiles;
create policy "profiles_select_policy" on public.profiles
  for select to authenticated
  using (auth.uid() = id or public.is_admin());

drop policy if exists "profiles_update_own" on public.profiles;
drop policy if exists "profiles_update_policy" on public.profiles;
create policy "profiles_update_policy" on public.profiles
  for update to authenticated
  using (auth.uid() = id or public.is_admin())
  with check (auth.uid() = id or public.is_admin());

-- 5. Hardened RLS Policies on Mandal Tables (requires approval + specific permission)

-- festival_seasons & mandal_settings (read: approved, write: admin or can_manage_settings)
do $$
declare
  tbl text;
begin
  foreach tbl in array array['mandal_settings', 'festival_seasons']
  loop
    execute format('drop policy if exists "%s_auth_select" on public.%I', tbl, tbl);
    execute format('drop policy if exists "%s_auth_insert" on public.%I', tbl, tbl);
    execute format('drop policy if exists "%s_auth_update" on public.%I', tbl, tbl);
    execute format('drop policy if exists "%s_auth_delete" on public.%I', tbl, tbl);

    execute format('create policy "%s_auth_select" on public.%I for select to authenticated using (public.is_approved_user())', tbl, tbl);
    execute format('create policy "%s_auth_insert" on public.%I for insert to authenticated with check (public.has_permission(''can_manage_settings''))', tbl, tbl);
    execute format('create policy "%s_auth_update" on public.%I for update to authenticated using (public.has_permission(''can_manage_settings'')) with check (public.has_permission(''can_manage_settings''))', tbl, tbl);
    execute format('create policy "%s_auth_delete" on public.%I for delete to authenticated using (public.is_admin())', tbl, tbl);
  end loop;
end;
$$;

-- contributors
drop policy if exists "contributors_auth_select" on public.contributors;
drop policy if exists "contributors_auth_insert" on public.contributors;
drop policy if exists "contributors_auth_update" on public.contributors;
drop policy if exists "contributors_auth_delete" on public.contributors;
create policy "contributors_auth_select" on public.contributors for select to authenticated using (public.is_approved_user());
create policy "contributors_auth_insert" on public.contributors for insert to authenticated with check (public.has_permission('can_manage_contributors'));
create policy "contributors_auth_update" on public.contributors for update to authenticated using (public.has_permission('can_manage_contributors') or public.has_permission('can_record_payments')) with check (public.has_permission('can_manage_contributors') or public.has_permission('can_record_payments'));
create policy "contributors_auth_delete" on public.contributors for delete to authenticated using (public.has_permission('can_delete_records'));

-- contribution_payments & receipts
do $$
declare
  tbl text;
begin
  foreach tbl in array array['contribution_payments', 'receipts']
  loop
    execute format('drop policy if exists "%s_auth_select" on public.%I', tbl, tbl);
    execute format('drop policy if exists "%s_auth_insert" on public.%I', tbl, tbl);
    execute format('drop policy if exists "%s_auth_update" on public.%I', tbl, tbl);
    execute format('drop policy if exists "%s_auth_delete" on public.%I', tbl, tbl);

    execute format('create policy "%s_auth_select" on public.%I for select to authenticated using (public.is_approved_user())', tbl, tbl);
    execute format('create policy "%s_auth_insert" on public.%I for insert to authenticated with check (public.has_permission(''can_record_payments''))', tbl, tbl);
    execute format('create policy "%s_auth_update" on public.%I for update to authenticated using (public.has_permission(''can_record_payments'')) with check (public.has_permission(''can_record_payments''))', tbl, tbl);
    execute format('create policy "%s_auth_delete" on public.%I for delete to authenticated using (public.has_permission(''can_delete_records''))', tbl, tbl);
  end loop;
end;
$$;

-- expenses
drop policy if exists "expenses_auth_select" on public.expenses;
drop policy if exists "expenses_auth_insert" on public.expenses;
drop policy if exists "expenses_auth_update" on public.expenses;
drop policy if exists "expenses_auth_delete" on public.expenses;
create policy "expenses_auth_select" on public.expenses for select to authenticated using (public.is_approved_user());
create policy "expenses_auth_insert" on public.expenses for insert to authenticated with check (public.has_permission('can_manage_expenses'));
create policy "expenses_auth_update" on public.expenses for update to authenticated using (public.has_permission('can_manage_expenses')) with check (public.has_permission('can_manage_expenses'));
create policy "expenses_auth_delete" on public.expenses for delete to authenticated using (public.has_permission('can_delete_records'));

-- budgets
drop policy if exists "budgets_auth_select" on public.budgets;
drop policy if exists "budgets_auth_insert" on public.budgets;
drop policy if exists "budgets_auth_update" on public.budgets;
drop policy if exists "budgets_auth_delete" on public.budgets;
create policy "budgets_auth_select" on public.budgets for select to authenticated using (public.is_approved_user());
create policy "budgets_auth_insert" on public.budgets for insert to authenticated with check (public.has_permission('can_manage_budgets'));
create policy "budgets_auth_update" on public.budgets for update to authenticated using (public.has_permission('can_manage_budgets')) with check (public.has_permission('can_manage_budgets'));
create policy "budgets_auth_delete" on public.budgets for delete to authenticated using (public.has_permission('can_delete_records'));

-- operations tables (volunteers, mandal_events, mandal_tasks, inventory_items)
do $$
declare
  tbl text;
begin
  foreach tbl in array array['volunteers', 'mandal_events', 'mandal_tasks', 'inventory_items']
  loop
    execute format('drop policy if exists "%s_auth_select" on public.%I', tbl, tbl);
    execute format('drop policy if exists "%s_auth_insert" on public.%I', tbl, tbl);
    execute format('drop policy if exists "%s_auth_update" on public.%I', tbl, tbl);
    execute format('drop policy if exists "%s_auth_delete" on public.%I', tbl, tbl);

    execute format('create policy "%s_auth_select" on public.%I for select to authenticated using (public.is_approved_user())', tbl, tbl);
    execute format('create policy "%s_auth_insert" on public.%I for insert to authenticated with check (public.has_permission(''can_manage_operations''))', tbl, tbl);
    execute format('create policy "%s_auth_update" on public.%I for update to authenticated using (public.has_permission(''can_manage_operations'')) with check (public.has_permission(''can_manage_operations''))', tbl, tbl);
    execute format('create policy "%s_auth_delete" on public.%I for delete to authenticated using (public.has_permission(''can_manage_operations'') or public.has_permission(''can_delete_records''))', tbl, tbl);
  end loop;
end;
$$;

-- entry_history (read: approved, insert: approved)
drop policy if exists "entry_history_auth_select" on public.entry_history;
drop policy if exists "entry_history_auth_insert" on public.entry_history;
create policy "entry_history_auth_select" on public.entry_history for select to authenticated using (public.is_approved_user());
create policy "entry_history_auth_insert" on public.entry_history for insert to authenticated with check (public.is_approved_user());
