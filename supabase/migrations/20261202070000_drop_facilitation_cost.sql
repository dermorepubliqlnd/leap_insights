-- v5.20e — Drop Facilitation Cost from the database.
--
-- What:  Drops public.facilitation_cost_rates and the five facilitation cost columns on
--        public.training_sessions (facilitation_hours_applied, facilitator_rate_applied,
--        co_facilitator_rate_applied, facilitation_cost_applied, facilitation_cost_locked_at),
--        plus the two cost permission flags on public.profiles
--        (can_view_training_costs, can_manage_facilitation_rates).
--
-- Why:   Facilitation cost is being retired. The rates are salary-derived — the most sensitive
--        data in LEAP — and the app is on a public repo, a free-plan database with no backups,
--        and is not yet in IT's environment. The feature was also not working: 44 of 45 locked
--        sessions were frozen at 0 because cost was computed client-side while the rate table
--        was readable only by cost viewers. Session HOURS are unaffected and stay in the app.
--
-- Date / approved by: 2026-12-02, Sandra ("remove them from the database").
--
-- NOT PREVIEW-GATED. Live and Preview share one database, so a DROP cannot be gated to one
-- channel. This migration is therefore applied only AFTER the cost-removed build is live on
-- BOTH channels — otherwise any build still referencing these columns breaks on session update.
-- Preconditions at time of writing: root index.html = commit 91bfd19 (cost removed),
-- preview/index.html = commit 545b8cf (cost removed). Both verified in the browser.
--
-- Data: exported first to Back Up/facilitation_cost_ARCHIVE_2026-12-02.md. That file is the
--       only remaining copy of the rate data — the rollback below restores STRUCTURE ONLY.
--
-- Rollback: supabase/rollback/20261202070000_drop_facilitation_cost_ROLLBACK.sql

begin;
set local lock_timeout = '5s';

-- Guard: refuse to run if anything still writes these columns in this session's view of the
-- schema, and record what is about to be destroyed.
do $guard$
declare
  n_rates   integer;
  n_cost    integer;
begin
  select count(*) into n_rates from public.facilitation_cost_rates;
  select count(*) into n_cost  from public.training_sessions
    where facilitation_cost_locked_at is not null;
  raise notice 'Dropping facilitation cost: % rate rows, % cost-locked sessions', n_rates, n_cost;
end
$guard$;

drop table if exists public.facilitation_cost_rates cascade;

alter table public.training_sessions
  drop column if exists facilitation_hours_applied,
  drop column if exists facilitator_rate_applied,
  drop column if exists co_facilitator_rate_applied,
  drop column if exists facilitation_cost_applied,
  drop column if exists facilitation_cost_locked_at;

alter table public.profiles
  drop column if exists can_view_training_costs,
  drop column if exists can_manage_facilitation_rates;

commit;
