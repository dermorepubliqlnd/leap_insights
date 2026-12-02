-- ROLLBACK for 20261202070000_drop_facilitation_cost.sql
--
-- Restores STRUCTURE ONLY. The row data is NOT recoverable from this file — reload it from
-- Back Up/facilitation_cost_ARCHIVE_2026-12-02.md if the feature is ever revived.
--
-- Note: the app no longer references any of these objects (root 91bfd19 / preview 545b8cf),
-- so running this rollback restores the columns but does not restore the feature.

begin;
set local lock_timeout = '5s';

create table if not exists public.facilitation_cost_rates (
  id                 text primary key,
  profile_id         uuid references public.profiles(id),
  monthly_cost_basis numeric,
  effective_from     date,
  effective_to       date,
  created_by         uuid references public.profiles(id),
  created_at         timestamptz not null default now(),
  updated_at         timestamptz not null default now()
);
alter table public.facilitation_cost_rates enable row level security;

alter table public.training_sessions
  add column if not exists facilitation_hours_applied    numeric,
  add column if not exists facilitator_rate_applied      numeric,
  add column if not exists co_facilitator_rate_applied   numeric,
  add column if not exists facilitation_cost_applied     numeric,
  add column if not exists facilitation_cost_locked_at   timestamptz;

alter table public.profiles
  add column if not exists can_view_training_costs       boolean not null default false,
  add column if not exists can_manage_facilitation_rates boolean not null default false;

commit;
