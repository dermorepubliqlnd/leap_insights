-- Undo 20261222160000_session_activity_progress. Removes the table and everything marked in it.
-- Export the table first if any activity has been marked. Audit log lines are kept.
begin;
set local lock_timeout = '5s';
drop table if exists public.session_activity_progress;
drop function if exists public.session_activity_progress_guard();
drop function if exists public.session_activity_progress_log();
commit;
notify pgrst, 'reload schema';
