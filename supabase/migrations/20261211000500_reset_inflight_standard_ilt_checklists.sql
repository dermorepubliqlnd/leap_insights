-- Move the in-flight Standard ILT checklists onto the rebuilt pre-training items.
--
-- What:  Rewrites session_checklists.items from the current Standard ILT Checklist template for
--        scheduled ILT sessions that still hold the old 10-item pre-training list, and ONLY where
--        no progress has been recorded on any item.
-- Why:   20261210134500 rebuilt the template, but a session snapshots its items at creation and a
--        template edit never flows back. Two scheduled sessions (TS-2026-096, 17 Dec; TS-2026-101,
--        15 Dec) were still carrying five pre items already marked Overdue under the old T-14/T-7
--        lead times. The owner asked for them to be moved across.
-- Note:  This has to run as the owner. trg_protect_session_checklist rejects ANY change to item
--        definitions, template_id or template_title on UPDATE for the authenticated role -- which
--        also means the application's own "Sync" and "Reset" actions behind the template-drift
--        banner currently fail with "Use the checklist actions to change progress." That is a
--        pre-existing bug in 20261127080539 (no carve-out for the sanctioned reset path), logged
--        in docs/STATUS.md; it is NOT addressed here.
-- Safety: The guard clause requires every item to be untouched -- no completedOn, no completedOnTs,
--         no isNA, no notes, no completionEvents, no completionState. A session with any recorded
--         progress is skipped, so re-running this can never discard a trainer's work.
--         Verified before writing: both sessions had zero recorded progress.
-- Date:  2026-12-11. Approved by Sandra Barlao, 11 Dec 2026, in session.
-- Rollback: supabase/rollback/20261211000500_reset_inflight_standard_ilt_checklists_ROLLBACK.sql
-- Release: Not preview-gated. session_checklists is shared data; both channels read these rows.

begin;
set local lock_timeout = '5s';

with tpl as (
  select * from public.checklist_templates
  where lower(btrim(title)) = 'standard ilt checklist'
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
  and s.status = 'scheduled'
  and s.delivery_type = 'ILT'
  and c.template_id = tpl.id
  and c.items is distinct from rebuilt.items
  and not exists (
    select 1 from jsonb_array_elements(c.items) item
    where item->>'completedOn' is not null
       or item->>'completedOnTs' is not null
       or coalesce((item->>'isNA')::boolean, false)
       or jsonb_array_length(coalesce(item->'notes','[]'::jsonb)) > 0
       or coalesce(jsonb_array_length(item->'completionEvents'), 0) > 0
       or item->>'completionState' is not null
  );

commit;
