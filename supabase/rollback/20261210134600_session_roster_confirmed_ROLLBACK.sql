-- Rollback for 20261210134600_session_roster_confirmed.sql
-- Drops the roster confirmation columns and their stamping trigger.
-- WARNING: dropping the columns discards any roster dates already recorded. Release the Preview
-- code that writes them FIRST, then run this, or the application will fail on write.

begin;
set local lock_timeout = '5s';

drop trigger if exists trg_zz_stamp_roster_confirmation on public.training_sessions;
drop function if exists trainer_checklist_private.stamp_roster_confirmation();

alter table public.training_sessions
  drop column if exists roster_confirmed_on,
  drop column if exists roster_confirmed_at,
  drop column if exists roster_confirmed_by;

commit;
