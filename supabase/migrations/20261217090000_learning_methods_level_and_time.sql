-- Learning Methods carry a suggested Kirkpatrick level and whether they count as learning time.
--
-- What:  Adds two nullable columns to public.learning_methods:
--          suggested_level           text, one of l1 | l2 | l3 | l4, or null
--          counts_as_learning_time   boolean, null meaning "yes"
-- Why:   The owner chose one list over two (17 Dec 2026). A method now answers both "what is this
--        activity" and "what does it measure", so picking Knowledge Test on a row can fill in L2,
--        and a break is simply a method that earns no learning time instead of two hardcoded ids
--        (lm_break, lm_lunch). Brief section 7 asked for exactly that: no hardcoded rules.
-- Date:  2026-12-17. Approved by Sandra Barlao, 17 Dec 2026. APPLIED 17 Dec 2026 via the
--        Supabase SQL editor: dry-run in a rolled-back transaction first, then applied, then the
--        columns and the check constraint read back from information_schema and pg_constraint.
-- How:   Both columns are nullable with no default and no backfill, so every existing method keeps
--        its present behaviour: no suggested level, counts as learning time. The app reads
--        counts_as_learning_time !== false, so null and true mean the same thing, and the two
--        hardcoded break presets stay as a fallback until an admin has set the flag.
-- Rollback: supabase/rollback/20261217090000_learning_methods_level_and_time_ROLLBACK.sql
-- Release: Not preview-gated. learning_methods is a shared settings list and both channels read
--          it. The columns are additive and nullable, so Live is unaffected until the Live build
--          carries the code that reads them.

begin;
set local lock_timeout = '5s';

alter table public.learning_methods
  add column if not exists suggested_level text,
  add column if not exists counts_as_learning_time boolean;

alter table public.learning_methods
  drop constraint if exists learning_methods_suggested_level_chk;
alter table public.learning_methods
  add constraint learning_methods_suggested_level_chk
  check (suggested_level is null or suggested_level in ('l1','l2','l3','l4'));

comment on column public.learning_methods.suggested_level is
  'Kirkpatrick level pre-filled on an activity row when this method is chosen; null = none. The designer can always override it.';
comment on column public.learning_methods.counts_as_learning_time is
  'false = scheduled time that is not learning (breaks, meals). null or true = counts toward planned learning time.';

commit;

-- Verification (run after applying):
--   select name, suggested_level, counts_as_learning_time from public.learning_methods order by name;
--   -- every existing row: both null. Nothing changes until an admin sets them in Settings.
