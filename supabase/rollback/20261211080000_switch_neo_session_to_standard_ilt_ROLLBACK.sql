-- Rollback for 20261211080000_switch_neo_session_to_standard_ilt.sql
--
-- Returns TS-2026-100 to the New Employee Orientation template and rebuilds its items from that
-- template. The single completion discarded by the forward migration ("Create / Confirm Training
-- Implementation in LEAP", completed 2026-12-10) is NOT restored -- re-tick it in the application
-- if this rollback is ever used. No other progress existed.

begin;
set local lock_timeout = '5s';

update public.training_sessions s
set checklist_template_id = t.id
from public.checklist_templates t
where lower(btrim(t.title)) = 'new employee orientation'
  and s.code = 'TS-2026-100';

with tpl as (
  select * from public.checklist_templates
  where lower(btrim(title)) = 'new employee orientation'
), rebuilt as (
  select coalesce(jsonb_agg(jsonb_build_object(
           'task', i->>'task',
           'description', coalesce(i->>'description',''),
           'phase', coalesce(i->>'phase','pre'),
           'timelineDays', coalesce((i->>'timelineDays')::integer,0),
           'mandatory', coalesce((i->>'mandatory')::boolean,false),
           'custom', false,
           'notes', '[]'::jsonb) order by entry.ordinality), '[]'::jsonb) as items
  from tpl, jsonb_array_elements(tpl.items) with ordinality entry(i, ordinality)
  where trainer_checklist_private.trainer_checklist_item_kind(tpl.title, entry.i) is distinct from 'schedule'
)
update public.session_checklists c
set items = rebuilt.items,
    template_id = tpl.id,
    template_title = tpl.title
from public.training_sessions s, tpl, rebuilt
where c.session_id = s.id
  and s.code = 'TS-2026-100';

commit;
