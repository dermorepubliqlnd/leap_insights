-- ROLLBACK for 20261222100000_session_full_design_and_stable_ids
-- Puts both functions back exactly as 20261206090000 and 20261206100000 left them, and removes the
-- three helpers. No table or record is touched: ids already filled, and the fuller copy on sessions
-- created meanwhile, stay. Both are extra information that earlier code ignores.

begin;
set local lock_timeout = '5s';

create or replace function public.lp_fill_eval_series_ids()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  new.assessments := public.lp_add_series_ids(new.assessments);
  new.evaluation_config := public.lp_eval_config_series_ids(new.evaluation_config);
  return new;
end;
$$;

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

drop function if exists public.lp_keep_phase_ids(jsonb,jsonb);
drop function if exists public.lp_keep_config_ids(jsonb,jsonb);
drop function if exists public.lp_keep_item_ids(jsonb,jsonb,text,text[],text[]);

commit;
