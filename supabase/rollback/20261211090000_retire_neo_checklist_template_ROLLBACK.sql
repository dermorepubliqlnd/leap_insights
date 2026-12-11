-- Rollback for 20261211090000_retire_neo_checklist_template.sql
-- Reactivates the New Employee Orientation checklist template and points LP-2026-001 back at it.
-- Note: the template still carries the old T-14 / T-7 lead times, so NEO sessions plotted inside
-- two weeks will again be created with items already overdue.

begin;
set local lock_timeout = '5s';

update public.checklist_templates
set is_active = true,
    updated_at = now()
where lower(btrim(title)) = 'new employee orientation';

update public.learning_programs p
set checklist_template_id = t.id,
    updated_at = now()
from public.checklist_templates t
where lower(btrim(t.title)) = 'new employee orientation'
  and p.code = 'LP-2026-001';

commit;
