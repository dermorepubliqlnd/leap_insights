-- Record which revision rules v5.55 can now detect on their own.
--
-- What:  Updates public.change_rules.detection. Thirty-seven rules move to 'row' (detected
--        individually), two stay 'group', one stays 'none'. No classification is touched, so every
--        choice an admin has made is preserved.
-- Why:   v5.54 shipped the rules with detection recorded honestly: most were 'group' (detected only
--        together with their neighbours) and four were 'none' (no detector at all). v5.55 splits the
--        detectors per item, so those rules now work on their own and the Settings page should stop
--        saying otherwise. _lpRuleClass ignores a rule marked 'none', so leaving this unapplied
--        would keep the new detectors switched off.
-- Date:  2026-12-18. Approved by Sandra Barlao, 18 Dec 2026.
-- Rollback: 20261218160000_change_rules_detection_v555_ROLLBACK.sql (restores the v5.54 values).
-- Release: Not preview-gated; change_rules is shared by both channels. Safe on Live: Live does not
--          yet carry the build that reads this table at all.
--
-- Still not individually detected, and why:
--   facilitator_accred  -- a contributor has no accreditation fields to compare.
--   resource_type       -- the learning-resources detector tells add from remove from rename by
--   resource_audience      count; a type or audience change inside a resource reads as a rename.

begin;
set local lock_timeout = '5s';

update public.change_rules set detection='row', detect_group=null, updated_at=now()
 where key in (
   'title_rename','delivery_type','category','description',
   'audience_levels','audience_departments','audience_scope','prereq_add','prereq_remove',
   'contrib_add','contrib_remove','contrib_role','contrib_owner','facilitator_add','facilitator_remove',
   'objective_add','objective_modify','objective_remove','objective_reorder',
   'activity_add','activity_remove','activity_rename','activity_reorder_in','activity_reorder_x',
   'activity_method','activity_level','activity_objectives','activity_completion',
   'activity_score','activity_evaluator','activity_timing','activity_duration',
   'folder_link','lms_link','resource_add','resource_remove','resource_rename');

update public.change_rules set detection='group', detect_group='resources', updated_at=now()
 where key in ('resource_type','resource_audience');

update public.change_rules set detection='none', detect_group=null, updated_at=now()
 where key = 'facilitator_accred';

-- The two rules whose seeded note described them as unenforced are now live; clear the stale note.
update public.change_rules set note=null, updated_at=now()
 where key in ('activity_duration') and note like 'Today a change to total duration%';

commit;

-- Verification (run after applying):
--   select detection, count(*) from public.change_rules group by detection order by detection;
--   -- expect row 37, group 2, none 1.
