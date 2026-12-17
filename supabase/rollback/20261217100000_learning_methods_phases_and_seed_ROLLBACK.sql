-- Rollback for 20261217100000_learning_methods_phases_and_seed.sql
--
-- Drops the column only. It deliberately does NOT undo the renames or delete the seeded methods:
-- by the time anyone rolls back, programs may reference the new methods by id, and deleting a
-- referenced method would break those designs. The app treats a missing applicable_phases as "all
-- phases", so dropping the column restores the previous dropdown behaviour on its own.
--
-- To undo the renames as well, run the six updates at the end, but only after confirming no
-- program relies on the new names in text the owner has written.

begin;
set local lock_timeout = '5s';

alter table public.learning_methods drop constraint if exists learning_methods_applicable_phases_chk;
alter table public.learning_methods drop column if exists applicable_phases;

commit;

-- Optional, and only if the seeded methods are unused:
--   update public.learning_methods set name='Presentation' where name='Lecture / Presentation';
--   update public.learning_methods set name='Discussion'   where name='Facilitated Discussion';
--   update public.learning_methods set name='Activity'     where name='Individual Activity';
--   update public.learning_methods set name='Role Play'    where name='Role-Play';
--   update public.learning_methods set name='Self-Study'   where name='Self-Paced eLearning';
--   update public.learning_methods set name='Video'        where name='Video-Based Learning';
