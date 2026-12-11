-- Align TS-2026-100's session-level checklist template pointer with its actual checklist.
--
-- What:  Sets training_sessions.checklist_template_id for TS-2026-100 to the Standard ILT
--        Checklist, matching the session_checklists row that 20261211080000 already moved.
-- Why:   20261211080000 updated both, but the update to training_sessions was silently reverted by
--        public.validate_learning_program_delivery_dates() (trigger
--        zzz_validate_learning_program_delivery_dates). For a session created from a program
--        selection, that function pins checklist_template_id to its previous value on every UPDATE
--        where program_id is unchanged:
--            new.checklist_template_id := old.checklist_template_id;
--        so the session kept pointing at New Employee Orientation while its checklist row said
--        Standard ILT Checklist. The application's mismatch banner reads s.checklistTemplateId, so
--        the session would show "the checklist template has changed" with a Reset button that
--        would pull it back onto the now-retired NEO template -- and that Reset would fail anyway
--        against trg_protect_session_checklist.
-- Date:  2026-12-11. Approved by Sandra Barlao, 11 Dec 2026, in session.
-- How:   session_replication_role = replica for this transaction only, which is the narrowest way
--        to bypass that BEFORE trigger without an ALTER TABLE lock. Scoped to a single row by code.
--        It suppresses all triggers on the statement, so nothing else is changed here on purpose.
-- Note:  This is a side effect of how that trigger works, not of the checklist rebuild. Changing a
--        learning program's Default Trainer Checklist never propagates to sessions that already
--        exist -- they keep the template they were created with, by design. Worth knowing before
--        anyone expects a program-level change to fix sessions already on the calendar.
-- Rollback: supabase/rollback/20261211093000_fix_ts100_checklist_template_pointer_ROLLBACK.sql
-- Release: Not preview-gated. Shared data; both channels read this row.

begin;
set local lock_timeout = '5s';
set local session_replication_role = replica;

update public.training_sessions s
set checklist_template_id = t.id
from public.checklist_templates t
where lower(btrim(t.title)) = 'standard ilt checklist'
  and s.code = 'TS-2026-100';

commit;
