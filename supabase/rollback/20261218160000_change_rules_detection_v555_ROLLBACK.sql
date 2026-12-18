-- Rollback for 20261218160000_change_rules_detection_v555.sql
-- Restores the detection values seeded by 20261218140000 (v5.54). Classifications are untouched by
-- both scripts, so nothing an admin chose is affected either way.
begin;
update public.change_rules set detection='group', detect_group='audience'
 where key in ('audience_levels','audience_departments','audience_scope');
update public.change_rules set detection='group', detect_group='prereq'
 where key in ('prereq_add','prereq_remove');
update public.change_rules set detection='group', detect_group='objectives'
 where key in ('objective_add','objective_modify','objective_remove');
update public.change_rules set detection='group', detect_group='wording'
 where key in ('activity_rename','activity_reorder_in','activity_method','activity_duration');
update public.change_rules set detection='group', detect_group='evaluations'
 where key in ('activity_level','activity_score','activity_evaluator','activity_timing');
update public.change_rules set detection='group', detect_group='resources'
 where key in ('resource_add','resource_remove','resource_rename','resource_type','resource_audience');
update public.change_rules set detection='none', detect_group=null
 where key in ('objective_reorder','activity_objectives','facilitator_accred');
commit;
