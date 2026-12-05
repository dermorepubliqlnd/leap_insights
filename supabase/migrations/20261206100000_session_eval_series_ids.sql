-- 20261206100000_session_eval_series_ids
-- What:  When a training session is created from a Learning Program, carry each evaluation item's
--        `seriesId` onto the session's working records, so a result recorded against a session can
--        be traced back to the measure it belongs to.
--          - l3_followups and l4_results are rebuilt field by field by this trigger, which is where
--            the id was dropped. Two keys added; everything else is copied VERBATIM from
--            20261018090000_lp_v511_rating_types_l3_baseline.
--          - session.assessments already carries the id (the application spreads the program's
--            assessment objects when it seeds the session), so it needs no change.
--          - evaluation_plan already holds the whole evaluation_config verbatim, ids included.
-- Why:   Stage 2 (docs/TRAINING_DESIGN_STAGE2.md). Without this the plan is identified but the
--        results are not, so a baseline and its reassessments cannot be compared without matching
--        on names. Owner approved 2026-12-05 ("so do the ID of cross").
--        Scope is deliberately narrow: IDENTITY ONLY. No completion rule, no compliance, no
--        enforcement change. Those remain for separate review.
--
-- RISK:  This trigger runs on every session created from a Learning Program. A fault here stops
--        sessions being created at all. Dry-run in a rolled-back transaction before applying.
--
-- Date:  2026-12-05 - Approved by: Sandra Barlao ("so do the ID of cross")
--        APPLIED 2026-12-05 after a dry run in a rolled-back transaction: the function compiled
--        and all 18 L3 items across the catalog rebuilt with a seriesId.
--        NOT YET PROVEN END TO END: no session has been created from a program since. The first
--        one created will exercise this path. Check its l3_followups carry a seriesId.
-- Rollback: supabase/rollback/20261206100000_session_eval_series_ids_ROLLBACK.sql

begin;
set local lock_timeout = '5s';

create or replace function public.snapshot_selected_program_information()
returns trigger language plpgsql set search_path to 'pg_catalog', 'public' as $function$
declare p public.learning_programs%rowtype;
begin
 if tg_op='INSERT' and new.program_link_origin='program_selection' then
   select * into p from public.learning_programs where id=new.program_id;
   if not found then raise exception 'Learning Program not found.' using errcode='23514'; end if;
   new.program_info_snapshot:=jsonb_build_object('code',p.code,'title',p.title,'version',p.version,'revision',p.revision,'description',p.description,'agenda',p.agenda,'deliveryType',p.delivery_type,'resourceUrl',p.resource_url,'allowedModalities',p.allowed_modalities,'effectiveFrom',p.effective_from,'effectiveTo',p.effective_to,'contributors',p.contributors);
   new.evaluation_plan:=coalesce(p.evaluation_config,'{}'::jsonb);
   new.l3_required:=coalesce((p.evaluation_config->'l3'->>'enabled')::boolean,false);
   new.l3_methods:=coalesce((select jsonb_agg(x->>'method') from jsonb_array_elements(coalesce(p.evaluation_config->'l3'->'items','[]'::jsonb)) x),'[]'::jsonb);
   new.l3_followups:=coalesce((select jsonb_agg(jsonb_build_object('seriesId',x->>'seriesId','method',x->>'method','responsible',coalesce(x->>'responsible',''),'timing',coalesce(x->>'timing','followup'),'daysAfter',nullif(x->>'daysAfter','')::integer,'notes',coalesce(x->>'notes',''),'dueDate',null,'rating',null,'evidence','','completedAt',null)) from jsonb_array_elements(coalesce(p.evaluation_config->'l3'->'items','[]'::jsonb)) x),'[]'::jsonb);
   new.l4_results:=coalesce((select jsonb_agg(jsonb_build_object('seriesId',x->>'seriesId','measure',x->>'measure','baseline',coalesce(x->>'baseline',''),'target',coalesce(x->>'target',''),'unit',coalesce(x->>'unit',''),'daysAfter',case when coalesce(x->>'daysAfter','') ~ '^[0-9]+$' then (x->>'daysAfter')::integer end,'actual','','notes','')) from jsonb_array_elements(coalesce(p.evaluation_config->'l4'->'items','[]'::jsonb)) x),'[]'::jsonb);
 elsif tg_op='UPDATE' and old.program_link_origin='program_selection' and new.program_id is not distinct from old.program_id then
   new.program_info_snapshot:=old.program_info_snapshot;
   new.evaluation_plan:=old.evaluation_plan;
   new.l3_required:=old.l3_required;
 end if;
 return new;
end $function$;

commit;
