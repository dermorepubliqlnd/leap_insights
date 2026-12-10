-- Record when a session's confirmed trainee roster was received.
--
-- What:  Adds roster_confirmed_on (the date the trainer says the confirmed list arrived),
--        plus server-stamped roster_confirmed_at / roster_confirmed_by recording when that date
--        was entered and by whom.
-- Why:   Roster-dependent checklist items -- Participant Roster Confirmed, Participants Enrolled
--        in LMS, Materials & Attendance Sheet Ready to Headcount -- cannot be done before the
--        confirmed list exists. Judging them against the session date marks trainers late for a
--        delay they do not own. With this date recorded, those items read "Late roster" instead
--        of "Overdue", and the delay becomes attributable to the requesting department.
--        The claimed date is self-reported; roster_confirmed_at is the server's record of when it
--        was keyed in, so a date claimed long after the fact is visible without policing it.
-- Date:  2026-12-10. Approved by Sandra Barlao, 10 Dec 2026, in session.
-- Order: ADDITIVE -- apply this BEFORE releasing the Preview code that writes it. The Preview UI
--        only shows the Roster received control when the column is present, so the code is inert
--        until this migration is applied.
-- Rollback: supabase/rollback/20261210134600_session_roster_confirmed_ROLLBACK.sql
-- Release: Not preview-gated. The columns are additive and nothing on Live reads or writes them.

begin;
set local lock_timeout = '5s';

alter table public.training_sessions
  add column if not exists roster_confirmed_on date,
  add column if not exists roster_confirmed_at timestamptz,
  add column if not exists roster_confirmed_by uuid;

comment on column public.training_sessions.roster_confirmed_on is
  'Date the confirmed trainee roster was received, entered by the trainer. Self-reported.';
comment on column public.training_sessions.roster_confirmed_at is
  'Server timestamp of when roster_confirmed_on was last set. Not client-writable.';

-- roster_confirmed_at / roster_confirmed_by are server-owned: a client value is always discarded.
-- Named trg_zz_* so it sorts after any existing before-trigger on this table; PostgreSQL fires
-- row triggers in alphabetical order.
create or replace function trainer_checklist_private.stamp_roster_confirmation()
returns trigger language plpgsql set search_path = '' as $$
declare
  stamp timestamptz := clock_timestamp();
begin
  if tg_op = 'INSERT' then
    if new.roster_confirmed_on is not null then
      new.roster_confirmed_at := stamp;
      new.roster_confirmed_by := auth.uid();
    else
      new.roster_confirmed_at := null;
      new.roster_confirmed_by := null;
    end if;
  elsif new.roster_confirmed_on is distinct from old.roster_confirmed_on then
    if new.roster_confirmed_on is null then
      new.roster_confirmed_at := null;
      new.roster_confirmed_by := null;
    else
      new.roster_confirmed_at := stamp;
      new.roster_confirmed_by := auth.uid();
    end if;
  else
    new.roster_confirmed_at := old.roster_confirmed_at;
    new.roster_confirmed_by := old.roster_confirmed_by;
  end if;
  return new;
end $$;

drop trigger if exists trg_zz_stamp_roster_confirmation on public.training_sessions;
create trigger trg_zz_stamp_roster_confirmation
  before insert or update on public.training_sessions
  for each row execute function trainer_checklist_private.stamp_roster_confirmation();

commit;
