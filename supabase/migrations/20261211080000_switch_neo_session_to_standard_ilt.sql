-- Move TS-2026-100 (New Employee Orientation, 18 Dec 2026) onto the Standard ILT Checklist.
--
-- What:  Repoints the session and its checklist row from the New Employee Orientation template to
--        the Standard ILT Checklist, rebuilds its items from that template, and carries across the
--        one completion that has a counterpart on the new list.
-- Why:   The NEO template still carries the old T-14 / T-7 lead times, so a session plotted on
--        10 Dec for 18 Dec was born with four items overdue and one late -- every T-14 row landed
--        on 4 Dec, six days before the session existed. NEO also still carries "Create / Confirm
--        Training Implementation in LEAP" as a MANUAL item; on the Standard ILT Checklist that row
--        is verified by LEAP from confirmed_at and is not a trainer task at all. The trainer had
--        ticked it on 10 Dec against a 4 Dec target and been marked Late for recording something
--        the application already knew.
-- Date:  2026-12-11. Approved by Sandra Barlao, 11 Dec 2026, in session.
--
-- Progress handling -- read this before re-running. Checked immediately before applying, two items
-- had been completed on this checklist:
--   * "Review Session Plan & Materials", completed 2026-12-11 -> CARRIED ACROSS onto
--     "Program Materials Accessible", which is the same confirmation on the new list. Its
--     completedOn and completedOnTs are preserved exactly, so the trainer keeps credit and the
--     timing recomputes against the new T-3 target (Dec 15) as On time.
--   * "Create / Confirm Training Implementation in LEAP", completed 2026-12-10 -> DROPPED. That
--     row does not exist on the Standard ILT Checklist; the database strips it, because the same
--     fact is read from training_sessions.confirmed_at and shown as an automatic, already-complete
--     row. Nothing is lost.
-- No other item had been started. The carry-over is driven by the mapping table below, so if more
-- items have been ticked since, EXTEND THAT TABLE before running -- anything not mapped is lost.
--
-- Note:  Must run as the owner. trg_protect_session_checklist rejects any change to template_id,
--        template_title or item definitions on UPDATE for the authenticated role -- see the Sync /
--        Reset bug recorded in docs/STATUS.md.
-- Scope: One session, matched by code. The NEO template itself is NOT retired here; that is a
--        separate decision still open.
-- Rollback: supabase/rollback/20261211080000_switch_neo_session_to_standard_ilt_ROLLBACK.sql
-- Release: Not preview-gated. Shared data; both channels read these rows.

begin;
set local lock_timeout = '5s';

update public.training_sessions s
set checklist_template_id = t.id
from public.checklist_templates t
where lower(btrim(t.title)) = 'standard ilt checklist'
  and s.code = 'TS-2026-100';

with tpl as (
  select * from public.checklist_templates
  where lower(btrim(title)) = 'standard ilt checklist'
), old_items as (
  select i->>'task' as task, i->>'completedOn' as c_on, i->>'completedOnTs' as c_ts
  from public.session_checklists c
  join public.training_sessions s on s.id = c.session_id
  cross join lateral jsonb_array_elements(c.items) i
  where s.code = 'TS-2026-100'
    and i->>'completedOn' is not null
), task_map(old_task, new_task) as (
  values ('Review Session Plan & Materials', 'Program Materials Accessible')
), carried as (
  select m.new_task, o.c_on, o.c_ts
  from old_items o
  join task_map m on m.old_task = o.task
), rebuilt as (
  select coalesce(jsonb_agg(jsonb_build_object(
           'task', entry.i->>'task',
           'description', coalesce(entry.i->>'description',''),
           'phase', coalesce(entry.i->>'phase','pre'),
           'timelineDays', coalesce((entry.i->>'timelineDays')::integer,0),
           'mandatory', coalesce((entry.i->>'mandatory')::boolean,false),
           'custom', false,
           'isNA', false,
           'completedOn', carried.c_on,
           'completedOnTs', carried.c_ts,
           'notes', '[]'::jsonb) order by entry.ordinality), '[]'::jsonb) as items
  from tpl
  cross join lateral jsonb_array_elements(tpl.items) with ordinality entry(i, ordinality)
  left join carried on carried.new_task = entry.i->>'task'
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
