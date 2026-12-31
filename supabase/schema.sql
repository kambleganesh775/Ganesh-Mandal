-- ============================================================================
-- Gopal Krishna Nagar Rahivasi Mandal (गोपाळ कृष्ण नगर रहिवासी मंडळ)
-- Supabase PostgreSQL Database Schema
--
-- IMPORTANT:
-- * This script contains NO demo data, NO sample users, and NO dummy records.
-- * Run this file FIRST in the Supabase SQL Editor, then run rls_policies.sql.
-- ============================================================================

create extension if not exists "pgcrypto";

-- Helper trigger to keep updated_at current
create or replace function public.handle_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = timezone('utc'::text, now());
  return new;
end;
$$;

-- 1. User Profiles (linked to auth.users)
create table if not exists public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  full_name text not null default '',
  phone text not null default '',
  role text not null default 'member' check (role in ('admin', 'treasurer', 'member')),
  preferred_language text not null default 'mr' check (preferred_language in ('mr', 'en')),
  created_at timestamptz not null default timezone('utc'::text, now()),
  updated_at timestamptz not null default timezone('utc'::text, now())
);

drop trigger if exists trg_profiles_updated_at on public.profiles;
create trigger trg_profiles_updated_at
  before update on public.profiles
  for each row execute function public.handle_updated_at();

-- Auto-create profile when a new user signs up
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer set search_path = public
as $$
begin
  insert into public.profiles (id, full_name, phone)
  values (
    new.id,
    coalesce(new.raw_user_meta_data ->> 'full_name', ''),
    coalesce(new.raw_user_meta_data ->> 'phone', '')
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- 2. Mandal Settings (singleton configuration row, empty UPI until set by admin)
create table if not exists public.mandal_settings (
  id int primary key default 1 check (id = 1),
  mandal_name_mr text not null default 'गोपाळ कृष्ण नगर रहिवासी मंडळ',
  mandal_name_en text not null default 'Gopal Krishna Nagar Rahivasi Mandal',
  est_year int not null default 1989,
  reg_no_mr text not null default 'महा/४३१/९५',
  reg_no_en text not null default 'Maha/431/95',
  upi_id text not null default '',
  payee_name text not null default 'Gopal Krishna Nagar Rahivasi Mandal',
  updated_by uuid references auth.users (id) on delete set null,
  updated_at timestamptz not null default timezone('utc'::text, now())
);

drop trigger if exists trg_mandal_settings_updated_at on public.mandal_settings;
create trigger trg_mandal_settings_updated_at
  before update on public.mandal_settings
  for each row execute function public.handle_updated_at();

-- 3. Festival Seasons (supports active year + archived years)
create table if not exists public.festival_seasons (
  id uuid primary key default gen_random_uuid(),
  season_year int not null unique check (season_year between 2000 and 9999),
  opening_balance bigint not null default 0 check (opening_balance between -99999999 and 99999999),
  is_active boolean not null default false,
  receipt_seq int not null default 0 check (receipt_seq >= 0),
  archived_at timestamptz,
  created_by uuid references auth.users (id) on delete set null,
  created_at timestamptz not null default timezone('utc'::text, now()),
  updated_at timestamptz not null default timezone('utc'::text, now())
);

-- Ensure at most one active season at a time
create unique index if not exists idx_festival_seasons_single_active
  on public.festival_seasons (is_active)
  where (is_active = true);

drop trigger if exists trg_festival_seasons_updated_at on public.festival_seasons;
create trigger trg_festival_seasons_updated_at
  before update on public.festival_seasons
  for each row execute function public.handle_updated_at();

-- 4. Contributors / Committee Members
create table if not exists public.contributors (
  id uuid primary key default gen_random_uuid(),
  season_id uuid not null references public.festival_seasons (id) on delete cascade,
  name_mr text not null check (char_length(trim(name_mr)) between 1 and 80),
  name_en text not null check (char_length(trim(name_en)) between 1 and 80),
  phone text not null default '',
  category text not null default 'unclassified' check (
    category in ('resident', 'shopkeeper', 'society', 'organization', 'individual', 'other', 'unclassified')
  ),
  category_custom text not null default '',
  expected_amount bigint not null check (expected_amount between 1 and 99999999),
  paid_amount bigint not null default 0 check (paid_amount >= 0 and paid_amount <= expected_amount),
  is_committee_member boolean not null default false,
  created_by uuid references auth.users (id) on delete set null,
  created_at timestamptz not null default timezone('utc'::text, now()),
  updated_at timestamptz not null default timezone('utc'::text, now())
);

create index if not exists idx_contributors_season on public.contributors (season_id);
create index if not exists idx_contributors_category on public.contributors (season_id, category);

drop trigger if exists trg_contributors_updated_at on public.contributors;
create trigger trg_contributors_updated_at
  before update on public.contributors
  for each row execute function public.handle_updated_at();

-- 5. Contribution Payments
create table if not exists public.contribution_payments (
  id uuid primary key default gen_random_uuid(),
  season_id uuid not null references public.festival_seasons (id) on delete cascade,
  contributor_id uuid not null references public.contributors (id) on delete restrict,
  payer_name_mr text not null check (char_length(trim(payer_name_mr)) between 1 and 80),
  payer_name_en text not null check (char_length(trim(payer_name_en)) between 1 and 80),
  amount bigint not null check (amount between 1 and 99999999),
  payment_mode text not null check (payment_mode in ('cash', 'upi', 'bank')),
  payment_date date not null,
  created_by uuid references auth.users (id) on delete set null,
  created_at timestamptz not null default timezone('utc'::text, now()),
  updated_at timestamptz not null default timezone('utc'::text, now())
);

create index if not exists idx_payments_season_date on public.contribution_payments (season_id, payment_date desc);
create index if not exists idx_payments_contributor on public.contribution_payments (contributor_id);

drop trigger if exists trg_payments_updated_at on public.contribution_payments;
create trigger trg_payments_updated_at
  before update on public.contribution_payments
  for each row execute function public.handle_updated_at();

-- 6. Receipts (unique sequential number per payment per season)
create table if not exists public.receipts (
  id uuid primary key default gen_random_uuid(),
  season_id uuid not null references public.festival_seasons (id) on delete cascade,
  payment_id uuid not null unique references public.contribution_payments (id) on delete cascade,
  receipt_number text not null unique,
  season_year int not null,
  payer_name_mr text not null,
  payer_name_en text not null,
  amount bigint not null check (amount > 0),
  payment_mode text not null check (payment_mode in ('cash', 'upi', 'bank')),
  payment_date date not null,
  revision int not null default 0,
  created_by uuid references auth.users (id) on delete set null,
  created_at timestamptz not null default timezone('utc'::text, now()),
  updated_at timestamptz not null default timezone('utc'::text, now())
);

create index if not exists idx_receipts_season on public.receipts (season_id, created_at desc);

drop trigger if exists trg_receipts_updated_at on public.receipts;
create trigger trg_receipts_updated_at
  before update on public.receipts
  for each row execute function public.handle_updated_at();

-- 7. Expenses (bill photo stored in Supabase Storage bucket `expense-bills`)
create table if not exists public.expenses (
  id uuid primary key default gen_random_uuid(),
  season_id uuid not null references public.festival_seasons (id) on delete cascade,
  name_mr text not null check (char_length(trim(name_mr)) between 1 and 80),
  name_en text not null check (char_length(trim(name_en)) between 1 and 80),
  amount bigint not null check (amount between 1 and 99999999),
  category text not null default 'other' check (
    category in ('mandap', 'decor', 'prasad', 'electric', 'transport', 'program', 'other')
  ),
  payment_mode text not null default 'unknown' check (
    payment_mode in ('cash', 'upi', 'bank', 'unknown')
  ),
  expense_date date,
  bill_storage_path text,
  created_by uuid references auth.users (id) on delete set null,
  created_at timestamptz not null default timezone('utc'::text, now()),
  updated_at timestamptz not null default timezone('utc'::text, now())
);

create index if not exists idx_expenses_season_date on public.expenses (season_id, expense_date desc);

drop trigger if exists trg_expenses_updated_at on public.expenses;
create trigger trg_expenses_updated_at
  before update on public.expenses
  for each row execute function public.handle_updated_at();

-- 8. Budgets (planned amount per expense category per season)
create table if not exists public.budgets (
  id uuid primary key default gen_random_uuid(),
  season_id uuid not null references public.festival_seasons (id) on delete cascade,
  category text not null check (
    category in ('mandap', 'decor', 'prasad', 'electric', 'transport', 'program', 'other')
  ),
  planned_amount bigint not null default 0 check (planned_amount between 0 and 99999999),
  updated_by uuid references auth.users (id) on delete set null,
  updated_at timestamptz not null default timezone('utc'::text, now()),
  unique (season_id, category)
);

drop trigger if exists trg_budgets_updated_at on public.budgets;
create trigger trg_budgets_updated_at
  before update on public.budgets
  for each row execute function public.handle_updated_at();

-- 9. Volunteers
create table if not exists public.volunteers (
  id uuid primary key default gen_random_uuid(),
  season_id uuid not null references public.festival_seasons (id) on delete cascade,
  name text not null check (char_length(trim(name)) between 1 and 100),
  name_mr text not null default '',
  role text not null default '',
  role_mr text not null default '',
  phone text not null default '',
  created_by uuid references auth.users (id) on delete set null,
  created_at timestamptz not null default timezone('utc'::text, now()),
  updated_at timestamptz not null default timezone('utc'::text, now())
);

create index if not exists idx_volunteers_season on public.volunteers (season_id);

-- 10. Mandal Events (Aarti & festival schedule)
create table if not exists public.mandal_events (
  id uuid primary key default gen_random_uuid(),
  season_id uuid not null references public.festival_seasons (id) on delete cascade,
  title text not null check (char_length(trim(title)) between 1 and 100),
  title_mr text not null default '',
  event_date date,
  event_time text not null default '',
  location text not null default '',
  location_mr text not null default '',
  volunteer_id uuid references public.volunteers (id) on delete set null,
  created_by uuid references auth.users (id) on delete set null,
  created_at timestamptz not null default timezone('utc'::text, now()),
  updated_at timestamptz not null default timezone('utc'::text, now())
);

create index if not exists idx_events_season on public.mandal_events (season_id, event_date);

-- 11. Mandal Tasks
create table if not exists public.mandal_tasks (
  id uuid primary key default gen_random_uuid(),
  season_id uuid not null references public.festival_seasons (id) on delete cascade,
  title text not null check (char_length(trim(title)) between 1 and 100),
  title_mr text not null default '',
  due_date date,
  volunteer_id uuid references public.volunteers (id) on delete set null,
  status text not null default 'open' check (status in ('open', 'done')),
  created_by uuid references auth.users (id) on delete set null,
  created_at timestamptz not null default timezone('utc'::text, now()),
  updated_at timestamptz not null default timezone('utc'::text, now())
);

create index if not exists idx_tasks_season on public.mandal_tasks (season_id, due_date);

-- 12. Inventory Items
create table if not exists public.inventory_items (
  id uuid primary key default gen_random_uuid(),
  season_id uuid not null references public.festival_seasons (id) on delete cascade,
  name text not null check (char_length(trim(name)) between 1 and 100),
  name_mr text not null default '',
  quantity int not null default 1 check (quantity between 0 and 999999),
  condition text not null default '',
  condition_mr text not null default '',
  created_by uuid references auth.users (id) on delete set null,
  created_at timestamptz not null default timezone('utc'::text, now()),
  updated_at timestamptz not null default timezone('utc'::text, now())
);

create index if not exists idx_inventory_season on public.inventory_items (season_id);

-- 13. Entry Edit History (Audit Log)
create table if not exists public.entry_history (
  id uuid primary key default gen_random_uuid(),
  season_id uuid not null references public.festival_seasons (id) on delete cascade,
  kind text not null check (kind in ('payment', 'expense', 'contributor')),
  entry_id uuid not null,
  receipt_number text not null default '',
  before_snapshot jsonb not null,
  after_snapshot jsonb not null,
  changed_by uuid references auth.users (id) on delete set null,
  changed_at timestamptz not null default timezone('utc'::text, now())
);

create index if not exists idx_entry_history_season on public.entry_history (season_id, changed_at desc);

-- ============================================================================
-- Atomic RPC Functions
-- ============================================================================

-- Record a contribution payment, update contributor paid_amount, and issue receipt atomically.
create or replace function public.record_contribution_payment(
  p_season_id uuid,
  p_contributor_id uuid,
  p_payer_name_mr text,
  p_payer_name_en text,
  p_amount bigint,
  p_payment_mode text,
  p_payment_date date
)
returns public.receipts
language plpgsql
security invoker
set search_path = public
as $$
declare
  v_season public.festival_seasons;
  v_contributor public.contributors;
  v_payment public.contribution_payments;
  v_receipt public.receipts;
  v_seq int;
  v_receipt_no text;
begin
  if auth.uid() is null then
    raise exception 'Authentication required';
  end if;

  if p_amount <= 0 or p_amount > 99999999 then
    raise exception 'Invalid payment amount';
  end if;

  if p_payment_mode not in ('cash', 'upi', 'bank') then
    raise exception 'Invalid payment mode';
  end if;

  select * into v_season
  from public.festival_seasons
  where id = p_season_id
  for update;

  if not found then
    raise exception 'Festival season not found';
  end if;

  select * into v_contributor
  from public.contributors
  where id = p_contributor_id and season_id = p_season_id
  for update;

  if not found then
    raise exception 'Contributor not found';
  end if;

  if v_contributor.paid_amount + p_amount > v_contributor.expected_amount then
    raise exception 'Payment amount exceeds pending contribution';
  end if;

  update public.contributors
  set paid_amount = paid_amount + p_amount
  where id = p_contributor_id;

  insert into public.contribution_payments (
    season_id, contributor_id, payer_name_mr, payer_name_en,
    amount, payment_mode, payment_date, created_by
  )
  values (
    p_season_id, p_contributor_id, trim(p_payer_name_mr), trim(p_payer_name_en),
    p_amount, p_payment_mode, p_payment_date, auth.uid()
  )
  returning * into v_payment;

  v_seq := v_season.receipt_seq + 1;
  update public.festival_seasons
  set receipt_seq = v_seq
  where id = p_season_id;

  v_receipt_no := 'MS-' || v_season.season_year::text || '-' || lpad(v_seq::text, 4, '0');

  insert into public.receipts (
    season_id, payment_id, receipt_number, season_year,
    payer_name_mr, payer_name_en, amount, payment_mode, payment_date,
    revision, created_by
  )
  values (
    p_season_id, v_payment.id, v_receipt_no, v_season.season_year,
    v_payment.payer_name_mr, v_payment.payer_name_en, v_payment.amount,
    v_payment.payment_mode, v_payment.payment_date, 0, auth.uid()
  )
  returning * into v_receipt;

  return v_receipt;
end;
$$;

-- Edit an existing contribution payment and keep contributor balance, receipt, and history in sync.
create or replace function public.edit_contribution_payment(
  p_payment_id uuid,
  p_new_contributor_id uuid,
  p_payer_name_mr text,
  p_payer_name_en text,
  p_amount bigint,
  p_payment_mode text,
  p_payment_date date
)
returns public.contribution_payments
language plpgsql
security invoker
set search_path = public
as $$
declare
  v_payment public.contribution_payments;
  v_old_contrib public.contributors;
  v_new_contrib public.contributors;
  v_receipt public.receipts;
  v_before jsonb;
  v_after jsonb;
  v_available bigint;
begin
  if auth.uid() is null then
    raise exception 'Authentication required';
  end if;

  select * into v_payment
  from public.contribution_payments
  where id = p_payment_id
  for update;

  if not found then
    raise exception 'Payment not found';
  end if;

  select * into v_old_contrib
  from public.contributors
  where id = v_payment.contributor_id
  for update;

  if p_new_contributor_id = v_payment.contributor_id then
    v_new_contrib := v_old_contrib;
    v_available := v_old_contrib.expected_amount - v_old_contrib.paid_amount + v_payment.amount;
  else
    select * into v_new_contrib
    from public.contributors
    where id = p_new_contributor_id and season_id = v_payment.season_id
    for update;
    if not found then
      raise exception 'Target contributor not found';
    end if;
    v_available := v_new_contrib.expected_amount - v_new_contrib.paid_amount;
  end if;

  if p_amount <= 0 or p_amount > v_available then
    raise exception 'Amount exceeds expected contribution';
  end if;

  v_before := jsonb_build_object(
    'contributor_id', v_payment.contributor_id,
    'name_mr', v_payment.payer_name_mr,
    'name_en', v_payment.payer_name_en,
    'amount', v_payment.amount,
    'payment_mode', v_payment.payment_mode,
    'payment_date', v_payment.payment_date
  );

  if p_new_contributor_id = v_payment.contributor_id then
    update public.contributors
    set paid_amount = paid_amount - v_payment.amount + p_amount
    where id = v_payment.contributor_id;
  else
    update public.contributors
    set paid_amount = paid_amount - v_payment.amount
    where id = v_payment.contributor_id;
    update public.contributors
    set paid_amount = paid_amount + p_amount
    where id = p_new_contributor_id;
  end if;

  update public.contribution_payments
  set contributor_id = p_new_contributor_id,
      payer_name_mr = trim(p_payer_name_mr),
      payer_name_en = trim(p_payer_name_en),
      amount = p_amount,
      payment_mode = p_payment_mode,
      payment_date = p_payment_date
  where id = p_payment_id
  returning * into v_payment;

  update public.receipts
  set payer_name_mr = v_payment.payer_name_mr,
      payer_name_en = v_payment.payer_name_en,
      amount = v_payment.amount,
      payment_mode = v_payment.payment_mode,
      payment_date = v_payment.payment_date,
      revision = revision + 1
  where payment_id = p_payment_id
  returning * into v_receipt;

  v_after := jsonb_build_object(
    'contributor_id', v_payment.contributor_id,
    'name_mr', v_payment.payer_name_mr,
    'name_en', v_payment.payer_name_en,
    'amount', v_payment.amount,
    'payment_mode', v_payment.payment_mode,
    'payment_date', v_payment.payment_date
  );

  insert into public.entry_history (
    season_id, kind, entry_id, receipt_number, before_snapshot, after_snapshot, changed_by
  )
  values (
    v_payment.season_id, 'payment', v_payment.id, coalesce(v_receipt.receipt_number, ''),
    v_before, v_after, auth.uid()
  );

  return v_payment;
end;
$$;

-- Start a new festival year and archive the current active year.
create or replace function public.start_new_festival_season(
  p_new_year int,
  p_opening_balance bigint
)
returns public.festival_seasons
language plpgsql
security invoker
set search_path = public
as $$
declare
  v_prev public.festival_seasons;
  v_new public.festival_seasons;
begin
  if auth.uid() is null then
    raise exception 'Authentication required';
  end if;

  select * into v_prev
  from public.festival_seasons
  where is_active = true
  for update;

  if found then
    if p_new_year <= v_prev.season_year then
      raise exception 'New year must be greater than current active year';
    end if;
    update public.festival_seasons
    set is_active = false,
        archived_at = timezone('utc'::text, now())
    where id = v_prev.id;
  end if;

  insert into public.festival_seasons (season_year, opening_balance, is_active, created_by)
  values (p_new_year, p_opening_balance, true, auth.uid())
  returning * into v_new;

  -- Copy committee/contributor directory with paid_amount reset to 0 if previous season exists
  if v_prev.id is not null then
    insert into public.contributors (
      season_id, name_mr, name_en, phone, category, category_custom,
      expected_amount, paid_amount, is_committee_member, created_by
    )
    select
      v_new.id, name_mr, name_en, phone, category, category_custom,
      expected_amount, 0, is_committee_member, auth.uid()
    from public.contributors
    where season_id = v_prev.id;
  end if;

  return v_new;
end;
$$;

-- Enable Supabase Realtime publications for live updates
do $$
declare
  t text;
begin
  foreach t in array array[
    'festival_seasons',
    'contributors',
    'contribution_payments',
    'receipts',
    'expenses',
    'budgets',
    'mandal_events',
    'mandal_tasks',
    'volunteers',
    'inventory_items',
    'mandal_settings'
  ]
  loop
    begin
      execute format('alter publication supabase_realtime add table public.%I', t);
    exception when duplicate_object then
      null;
    end;
  end loop;
end;
$$;
