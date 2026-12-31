-- ============================================================================
-- Gopal Krishna Nagar Rahivasi Mandal (गोपाळ कृष्ण नगर रहिवासी मंडळ)
-- Row Level Security (RLS) & Storage Bucket Policies
--
-- Run this file SECOND in the Supabase SQL Editor (after schema.sql).
-- ============================================================================

-- Enable RLS on all application tables
alter table public.profiles enable row level security;
alter table public.mandal_settings enable row level security;
alter table public.festival_seasons enable row level security;
alter table public.contributors enable row level security;
alter table public.contribution_payments enable row level security;
alter table public.receipts enable row level security;
alter table public.expenses enable row level security;
alter table public.budgets enable row level security;
alter table public.volunteers enable row level security;
alter table public.mandal_events enable row level security;
alter table public.mandal_tasks enable row level security;
alter table public.inventory_items enable row level security;
alter table public.entry_history enable row level security;

-- Grant base schema, table, and RPC privileges to authenticated users
-- (RLS policies below still enforce row-level security)
grant usage on schema public to authenticated;
grant select, insert, update on public.profiles to authenticated;
grant select, insert, update, delete on
  public.mandal_settings,
  public.festival_seasons,
  public.contributors,
  public.contribution_payments,
  public.receipts,
  public.expenses,
  public.budgets,
  public.volunteers,
  public.mandal_events,
  public.mandal_tasks,
  public.inventory_items
to authenticated;
grant select, insert on public.entry_history to authenticated;
grant execute on function public.record_contribution_payment(uuid, uuid, text, text, bigint, text, date) to authenticated;
grant execute on function public.edit_contribution_payment(uuid, uuid, text, text, bigint, text, date) to authenticated;
grant execute on function public.start_new_festival_season(int, bigint) to authenticated;

-- 1. Profiles: users can view and update their own profile
drop policy if exists "profiles_select_own" on public.profiles;
create policy "profiles_select_own" on public.profiles
  for select to authenticated
  using (auth.uid() = id);

drop policy if exists "profiles_update_own" on public.profiles;
create policy "profiles_update_own" on public.profiles
  for update to authenticated
  using (auth.uid() = id)
  with check (auth.uid() = id);

drop policy if exists "profiles_insert_own" on public.profiles;
create policy "profiles_insert_own" on public.profiles
  for insert to authenticated
  with check (auth.uid() = id);

-- 2. Authenticated committee access policies for Mandal tables
-- Note: For stricter multi-role setups, replace `to authenticated` with a role check
-- on `public.profiles.role in ('admin', 'treasurer')`.
do $$
declare
  tbl text;
begin
  foreach tbl in array array[
    'mandal_settings',
    'festival_seasons',
    'contributors',
    'contribution_payments',
    'receipts',
    'expenses',
    'budgets',
    'volunteers',
    'mandal_events',
    'mandal_tasks',
    'inventory_items'
  ]
  loop
    execute format('drop policy if exists "%s_auth_select" on public.%I', tbl, tbl);
    execute format(
      'create policy "%s_auth_select" on public.%I for select to authenticated using (true)',
      tbl, tbl
    );

    execute format('drop policy if exists "%s_auth_insert" on public.%I', tbl, tbl);
    execute format(
      'create policy "%s_auth_insert" on public.%I for insert to authenticated with check (true)',
      tbl, tbl
    );

    execute format('drop policy if exists "%s_auth_update" on public.%I', tbl, tbl);
    execute format(
      'create policy "%s_auth_update" on public.%I for update to authenticated using (true) with check (true)',
      tbl, tbl
    );

    execute format('drop policy if exists "%s_auth_delete" on public.%I', tbl, tbl);
    execute format(
      'create policy "%s_auth_delete" on public.%I for delete to authenticated using (true)',
      tbl, tbl
    );
  end loop;
end;
$$;

-- 3. Entry history is append-only (select + insert only)
drop policy if exists "entry_history_auth_select" on public.entry_history;
create policy "entry_history_auth_select" on public.entry_history
  for select to authenticated
  using (true);

drop policy if exists "entry_history_auth_insert" on public.entry_history;
create policy "entry_history_auth_insert" on public.entry_history
  for insert to authenticated
  with check (auth.uid() = changed_by or changed_by is null);

-- 4. Supabase Storage Bucket for Expense Bills (private bucket)
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'expense-bills',
  'expense-bills',
  false,
  2097152, -- 2 MB max
  array['image/jpeg', 'image/png', 'image/webp']
)
on conflict (id) do update set
  public = false,
  file_size_limit = 2097152,
  allowed_mime_types = array['image/jpeg', 'image/png', 'image/webp'];

drop policy if exists "expense_bills_select" on storage.objects;
create policy "expense_bills_select" on storage.objects
  for select to authenticated
  using (bucket_id = 'expense-bills');

drop policy if exists "expense_bills_insert" on storage.objects;
create policy "expense_bills_insert" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'expense-bills');

drop policy if exists "expense_bills_update" on storage.objects;
create policy "expense_bills_update" on storage.objects
  for update to authenticated
  using (bucket_id = 'expense-bills')
  with check (bucket_id = 'expense-bills');

drop policy if exists "expense_bills_delete" on storage.objects;
create policy "expense_bills_delete" on storage.objects
  for delete to authenticated
  using (bucket_id = 'expense-bills');
