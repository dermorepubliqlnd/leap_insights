-- Rollback for 20261211093000_fix_ts100_checklist_template_pointer.sql
-- Points TS-2026-100's session-level checklist template back at New Employee Orientation.
-- Only meaningful alongside the rollback of 20261211080000; on its own it re-creates the
-- mismatch between the session pointer and its checklist row.

begin;
set local lock_timeout = '5s';
set local session_replication_role = replica;

update public.training_sessions s
set checklist_template_id = t.id
from public.checklist_templates t
where lower(btrim(t.title)) = 'new employee orientation'
  and s.code = 'TS-2026-100';

commit;
