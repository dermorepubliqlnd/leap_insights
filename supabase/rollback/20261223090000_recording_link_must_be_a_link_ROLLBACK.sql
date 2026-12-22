-- Undo 20261223090000: any text is accepted as a recording link again. No data changes.
begin;
set local lock_timeout = '5s';
drop trigger if exists trg_require_real_recording_link on public.training_sessions;
drop function if exists private.require_real_recording_link();
commit;
