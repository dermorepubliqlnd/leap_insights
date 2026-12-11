-- Retire the New Employee Orientation checklist template.
--
-- What:  Points the NEO learning program (LP-2026-001, v1, active, ILT) at the Standard ILT
--        Checklist as its Default Trainer Checklist, and marks the New Employee Orientation
--        checklist template inactive. The template row is KEPT, not deleted -- completed and
--        cancelled NEO sessions hold their own item snapshots and must stay readable, and
--        learning_programs.checklist_template_id is ON DELETE RESTRICT.
-- Why:   The NEO template still carries the old T-14 / T-7 lead times, so any NEO session plotted
--        inside two weeks is born overdue -- which is what happened to TS-2026-100, created 10 Dec
--        for 18 Dec delivery, where every T-14 row landed on 4 Dec. It also still carries
--        "Create / Confirm Training Implementation in LEAP" as a manual item, which the Standard
--        ILT Checklist reads from confirmed_at instead, and it gets none of the four automatic
--        verifications because trainer_checklist_item_kind() matches on the Standard ILT title.
-- Date:  2026-12-11. Approved by Sandra Barlao, 11 Dec 2026, in session.
-- Lost:  The NEO-specific rows have no counterpart on the standard list and will not appear on
--        future NEO sessions: Send Initial Notice to New Hires & Managers, Create Initial
--        Participant Roster, Send New Hire & Manager Reminder, Finalize Participant Roster with
--        HR, Arrange Site Access / Inter-Site Requirements, Send Final Participant Reminder.
--        Trainers can still add any of these per session as a custom item. The owner accepted this.
-- Scope: No NEO session is in flight -- TS-2026-100 was moved onto the Standard ILT Checklist by
--        20261211080000. Sessions already completed or cancelled are untouched; they carry their
--        own snapshot and the template row remains for reference.
-- Note:  An inactive template stays selectable on a program that already points at it (the picker
--        keeps the current value and labels it "inactive"), so nothing breaks for historical data.
-- Rollback: supabase/rollback/20261211090000_retire_neo_checklist_template_ROLLBACK.sql
-- Release: Not preview-gated. Shared data; both channels read these rows.

begin;
set local lock_timeout = '5s';

-- 1. Repoint the NEO learning program's default checklist.
update public.learning_programs p
set checklist_template_id = t.id,
    updated_at = now()
from public.checklist_templates t
where lower(btrim(t.title)) = 'standard ilt checklist'
  and p.code = 'LP-2026-001';

-- 2. Retire the template itself.
update public.checklist_templates
set is_active = false,
    updated_at = now()
where lower(btrim(title)) = 'new employee orientation';

commit;
