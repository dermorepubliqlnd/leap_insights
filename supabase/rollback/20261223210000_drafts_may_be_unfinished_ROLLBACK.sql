-- Rollback for 20261223210000: the three checks apply to every status again.
-- It stops, changing nothing, while any draft has an unfinished row. Finish or delete those drafts first.
begin;
set local lock_timeout = '5s';
alter table public.learning_programs
  drop constraint learning_programs_agenda_valid,
  drop constraint learning_programs_l2_valid,
  drop constraint learning_programs_levels_valid,
  add constraint learning_programs_agenda_valid check (public.learning_program_agenda_valid(agenda)),
  add constraint learning_programs_l2_valid check (public.learning_program_l2_valid(evaluation_config, assessments)),
  add constraint learning_programs_levels_valid check (public.learning_program_levels_valid(evaluation_config));
commit;
