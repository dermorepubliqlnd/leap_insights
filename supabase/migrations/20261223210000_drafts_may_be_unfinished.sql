-- 20261223210000_drafts_may_be_unfinished
-- What:  A draft training may be saved with unfinished rows (an activity without a name, minutes or timing). The same
--        three completeness checks still apply, word for word, once it is submitted for review or published.
-- Why:   Sandra, 23 Dec 2026: "that's why it's a draft. what's important is all of these important and required data
--        are in before submitting for review."
-- Safe:  Three check constraints on learning_programs are replaced by the same check with an exception for drafts that
--        are not in review. It only loosens, so every existing row passes. No record, function or access rule changes.
-- Scope: SHARED DATABASE (Live and Preview). The Live screen keeps its own stricter check until the next release.
-- Date:  2026-12-23. Approval and applied status: docs/STATUS.md.
-- Rollback: 20261223210000_drafts_may_be_unfinished_ROLLBACK.sql
begin;
set local lock_timeout = '5s';
alter table public.learning_programs
  drop constraint learning_programs_agenda_valid,
  drop constraint learning_programs_l2_valid,
  drop constraint learning_programs_levels_valid,
  add constraint learning_programs_agenda_valid check ((status = 'draft' and review_status is distinct from 'pending') or public.learning_program_agenda_valid(agenda)),
  add constraint learning_programs_l2_valid check ((status = 'draft' and review_status is distinct from 'pending') or public.learning_program_l2_valid(evaluation_config, assessments)),
  add constraint learning_programs_levels_valid check ((status = 'draft' and review_status is distinct from 'pending') or public.learning_program_levels_valid(evaluation_config));
commit;
