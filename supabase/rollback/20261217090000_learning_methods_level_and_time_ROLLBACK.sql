-- Rollback for 20261217090000_learning_methods_level_and_time.sql
--
-- Safe at any point. Dropping the columns loses only the mappings an admin has set since the
-- migration; the app falls straight back to its previous behaviour, because it reads
-- counts_as_learning_time !== false (so a missing value counts as learning time) and treats a
-- missing suggested_level as "no suggestion". The two hardcoded break presets were never removed.

begin;
set local lock_timeout = '5s';

alter table public.learning_methods drop constraint if exists learning_methods_suggested_level_chk;
alter table public.learning_methods drop column if exists suggested_level;
alter table public.learning_methods drop column if exists counts_as_learning_time;

commit;
