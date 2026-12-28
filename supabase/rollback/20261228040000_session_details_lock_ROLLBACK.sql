-- Undo 20261228040000: the database accepts changes to session details after delivery again (the screen still locks them).
-- The details_correction column stays, because it may hold reasons and app v5.135 sends it.
begin;
set local lock_timeout = '5s';
drop trigger if exists trg_lock_delivered_session_details on public.training_sessions;
drop function if exists private.lock_delivered_session_details();
commit;
