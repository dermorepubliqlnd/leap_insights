-- 20261228080000_l3_may_be_done_early
-- What:  Lets a learner's L3 rating be completed before its due date. The due date is the deadline, not the opening date.
-- Why:   Sandra, 28 Dec 2026 ("this can be done early, with the due date the latest deadline").
-- How:   Takes one check out of session_activity_progress_guard(); everything else in it stays. It stops, changing nothing,
--        if the function is not the one expected.
-- Still refused: a completion date in the future, a rating outside 1-5, L3 marked done with no rating, any learner
--        follow-through before delivery is complete. L4 is not part of this.
-- Scope: SHARED DATABASE. Live keeps blocking early ratings on screen until the app is released; no record is changed.
-- Date:  2026-12-28. Applied status: docs/STATUS.md. Rollback: 20261228080000_l3_may_be_done_early_ROLLBACK.sql
begin;
set local lock_timeout = '5s';
do $m$
declare d text := pg_get_functiondef('public.session_activity_progress_guard()'::regprocedure);
  a text := 'if new.activity_key like ''l3:%'' and new.state = ''done'' then'; z text := 'new.updated_at := now(); new.updated_by := auth.uid();';
  p int := strpos(d,a); q int;
begin
  q := strpos(substr(d,p),z);
  if p = 0 or q = 0 or q > 700 or strpos(d,'L3 can be completed on or after its due date') = 0 then raise exception 'STOPPED, nothing changed: the check was not found.'; end if;
  execute left(d,p-1) || substr(d,p+q-1);
end $m$;
commit;
