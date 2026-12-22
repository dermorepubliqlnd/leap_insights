-- 20261222100000_session_full_design_and_stable_ids
-- What:  P1 of the program-driven session work.
--   (a) A session created from a Learning Program keeps the WHOLE approved design. The snapshot
--       trigger rebuilt program_info_snapshot on insert without `components`, so the pre- and
--       post-training activities and the objectives were dropped even though the app sent them
--       (v5.53 recorded this as closed; it was not). Also added: L2 assessments, learning resources, target audience,
--       prerequisites, delivery parts, duration, LMS course link, program and family ids.
--       Every key the snapshot had before is unchanged.
--   (b) Pre- and post-training activities get a permanent `id`; L1 rows get a `seriesId`.
--   (c) IDs survive a save. Both app channels rebuild evaluation rows without their seriesId, so the
--       old trigger issued a NEW id on every draft save. An item arriving without an id now takes
--       back the id of the same item in the stored row; a duplicated id is replaced.
--   (d) One-time fill of missing ids on existing programs. Checked in the same transaction: if
--       anything other than ids would change, the whole file is undone.
-- Why:   Sandra Barlao, 22 Dec 2026 ("ok work on P1 for now").
-- Scope: SHARED DATABASE, so Live and Preview both get it. Not preview-gated: it adds information
--        and identity, refuses nothing, and changes no screen, report, KPI, or compliance count.
--        Existing sessions are NOT changed; only sessions created afterwards carry the full design.
-- Date:  2026-12-22 - Approved by: Sandra Barlao ("ok", 22 Dec 2026). Applied status: docs/STATUS.md.
-- Rollback: supabase/rollback/20261222100000_session_full_design_and_stable_ids_ROLLBACK.sql

begin;
set local lock_timeout = '5s';

do $guard$
declare a text; b text;
begin
  select md5(regexp_replace(prosrc,'\s+','','g')) into a from pg_proc where oid='public.lp_fill_eval_series_ids()'::regprocedure;
  select md5(regexp_replace(prosrc,'\s+','','g')) into b from pg_proc where oid='public.snapshot_selected_program_information()'::regprocedure;
  if a is distinct from 'e3803206fce1bfadc74e718bb4ff0e87' or b is distinct from '326b0173204f5fae5a6e77f868247ccf' then
    raise exception 'STOPPED, nothing changed: the live functions are not the versions this file expects (% / %).',a,b;
  end if;
end $guard$;

-- Fills missing or duplicated ids in one list. k1 = exact match keys, k2 = looser keys.
create or replace function public.lp_keep_item_ids(items jsonb, old_items jsonb, id_key text, k1 text[], k2 text[])
returns jsonb language plpgsql volatile set search_path = '' as $fn$
declare
  res jsonb := '[]'::jsonb; e jsonb; o jsonb; v text; sig text; keys text[];
  given text[] := '{}'; used text[] := '{}'; pass int;
  todo int[] := '{}'; still int[]; i int; n int; olds jsonb;
begin
  if items is null or jsonb_typeof(items) <> 'array' then return items; end if;
  olds := case when jsonb_typeof(old_items) = 'array' then old_items else '[]'::jsonb end;
  n := jsonb_array_length(items);
  for i in 0..n-1 loop
    e := items->i;
    if jsonb_typeof(e) = 'object' then
      v := nullif(e->>id_key,'');
      if v is null or v = any(used) then todo := todo || i; e := e - id_key;
      else used := used || v; end if;
    end if;
    res := res || jsonb_build_array(e);
  end loop;
  foreach pass in array array[1,2] loop
    keys := case pass when 1 then k1 else k2 end; still := '{}';
    foreach i in array todo loop
      e := res->i; v := null;
      select string_agg(lower(btrim(coalesce(e->>k,''))),chr(31) order by ord) into sig from unnest(keys) with ordinality u(k,ord);
      if coalesce(e->>keys[1],'') <> '' then
        for o in select x from jsonb_array_elements(olds) x loop
          continue when jsonb_typeof(o) <> 'object' or nullif(o->>id_key,'') is null or o->>id_key = any(used);
          if sig = (select string_agg(lower(btrim(coalesce(o->>k,''))),chr(31) order by ord) from unnest(keys) with ordinality u(k,ord)) then
            v := o->>id_key; exit;
          end if;
        end loop;
      end if;
      if v is null then still := still || i;
      else used := used || v; res := jsonb_set(res,array[i::text],e || jsonb_build_object(id_key,v)); end if;
    end loop;
    todo := still;
  end loop;
  foreach i in array todo loop
    res := jsonb_set(res,array[i::text],(res->i) || jsonb_build_object(id_key,gen_random_uuid()::text));
  end loop;
  return res;
end $fn$;

create or replace function public.lp_keep_config_ids(cfg jsonb, old_cfg jsonb)
returns jsonb language plpgsql volatile set search_path = '' as $fn$
begin
  if cfg is null or jsonb_typeof(cfg) <> 'object' then return cfg; end if;
  if jsonb_typeof(cfg->'l1Items') = 'array' then
    cfg := jsonb_set(cfg,'{l1Items}',public.lp_keep_item_ids(cfg->'l1Items',old_cfg->'l1Items','seriesId',array['title','phase'],array['title'])); end if;
  if jsonb_typeof(cfg->'l3'->'items') = 'array' then
    cfg := jsonb_set(cfg,'{l3,items}',public.lp_keep_item_ids(cfg->'l3'->'items',old_cfg->'l3'->'items','seriesId',array['method','title','timing','daysAfter'],array['method','title'])); end if;
  if jsonb_typeof(cfg->'l4'->'items') = 'array' then
    cfg := jsonb_set(cfg,'{l4,items}',public.lp_keep_item_ids(cfg->'l4'->'items',old_cfg->'l4'->'items','seriesId',array['measure','title','daysAfter'],array['measure','title'])); end if;
  return cfg;
end $fn$;

create or replace function public.lp_keep_phase_ids(comps jsonb, old_comps jsonb)
returns jsonb language plpgsql volatile set search_path = '' as $fn$
declare res jsonb := '[]'::jsonb; c jsonb; o jsonb; ph text; olds jsonb := '[]'::jsonb;
begin
  if comps is null or jsonb_typeof(comps) <> 'array' then return comps; end if;
  if jsonb_typeof(old_comps) = 'array' then
    select x into o from jsonb_array_elements(old_comps) x where x->>'type' = 'training_design_phases' limit 1;
    -- both phases together, so an activity moved between them keeps its id
    olds := (case when jsonb_typeof(o->'pre')='array' then o->'pre' else '[]'::jsonb end)
         || (case when jsonb_typeof(o->'post')='array' then o->'post' else '[]'::jsonb end);
  end if;
  for c in select x from jsonb_array_elements(comps) with ordinality t(x,ord) order by ord loop
    if c->>'type' = 'training_design_phases' then
      foreach ph in array array['pre','post'] loop
        if jsonb_typeof(c->ph) = 'array' then
          c := jsonb_set(c,array[ph],public.lp_keep_item_ids(c->ph,olds,'id',array['title','daysBefore','daysAfter'],array['title']));
          -- an id taken by the first phase is not offered to the second
          select coalesce(jsonb_agg(x),'[]'::jsonb) into olds from jsonb_array_elements(olds) x
            where not exists(select 1 from jsonb_array_elements(c->ph) y where y->>'id' = x->>'id');
        end if;
      end loop;
    end if;
    res := res || jsonb_build_array(c);
  end loop;
  return res;
end $fn$;

-- Same trigger and name as 20261206090000: it must still run AFTER learning_program_used_content_lock.
create or replace function public.lp_fill_eval_series_ids()
returns trigger language plpgsql security definer set search_path = '' as $$
declare has_old boolean := tg_op = 'UPDATE';
begin
  new.assessments := public.lp_keep_item_ids(new.assessments, case when has_old then old.assessments end, 'seriesId', array['name','phase'], array['name']);
  new.evaluation_config := public.lp_keep_config_ids(new.evaluation_config, case when has_old then old.evaluation_config end);
  new.components := public.lp_keep_phase_ids(new.components, case when has_old then old.components end);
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
   new.program_info_snapshot:=jsonb_build_object('code',p.code,'title',p.title,'version',p.version,'revision',p.revision,'description',p.description,'agenda',p.agenda,'deliveryType',p.delivery_type,'resourceUrl',p.resource_url,'allowedModalities',p.allowed_modalities,'effectiveFrom',p.effective_from,'effectiveTo',p.effective_to,'contributors',p.contributors) || jsonb_build_object(
     'snapshotVersion',2,'copiedAt',now(),'programId',p.id,'programFamilyId',p.program_family_id,
     'components',coalesce(p.components,'[]'::jsonb),
     'assessments',coalesce(p.assessments,'[]'::jsonb),
     'deliveryParts',p.delivery_parts,'durationHours',p.duration_hours,'durationMinutes',p.duration_minutes,
     'learningResources',coalesce(p.learning_resources,'[]'::jsonb),
     'lmsCourseUrl',to_jsonb(p)->'lms_course_url',
     'prerequisiteProgramIds',to_jsonb(p.prerequisite_program_ids),'prerequisiteItemIds',to_jsonb(p.prerequisite_item_ids),
     'audienceAllLevels',p.audience_all_levels,'audienceLevelIds',to_jsonb(p.audience_level_ids),
     'audienceAllDepartments',p.audience_all_departments,'audienceDepartmentIds',to_jsonb(p.audience_department_ids));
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

-- (d) one-time fill, with a check that nothing but ids changed
create temporary table p1_before on commit drop as
  select id, assessments, evaluation_config, components, md5((to_jsonb(p) - 'assessments' - 'evaluation_config' - 'components')::text) as rest
  from public.learning_programs p;

alter table public.learning_programs disable trigger user;
update public.learning_programs p
   set assessments       = public.lp_keep_item_ids(assessments, null, 'seriesId', array['name','phase'], array['name']),
       evaluation_config = public.lp_keep_config_ids(evaluation_config, null),
       components        = public.lp_keep_phase_ids(components, null);
alter table public.learning_programs enable trigger user;

-- true when b equals a except for ids that were missing in a and are now filled
create or replace function pg_temp.only_ids_added(a jsonb, b jsonb) returns boolean language plpgsql as $t$
declare k text; i int;
begin
  if a is null or b is null or jsonb_typeof(a) <> jsonb_typeof(b) then return a is not distinct from b; end if;
  if jsonb_typeof(a) = 'object' then
    for k in select jsonb_object_keys(a) loop
      if k in ('id','seriesId') and coalesce(a->>k,'') = '' then continue; end if;
      if not (b ? k) or not pg_temp.only_ids_added(a->k,b->k) then return false; end if;
    end loop;
    return not exists(select 1 from jsonb_object_keys(b) x where not (a ? x) and x not in ('id','seriesId'));
  elsif jsonb_typeof(a) = 'array' then
    if jsonb_array_length(a) <> jsonb_array_length(b) then return false; end if;
    for i in 0..jsonb_array_length(a)-1 loop
      if not pg_temp.only_ids_added(a->i,b->i) then return false; end if;
    end loop;
    return true;
  end if;
  return a = b;
end $t$;

do $check$
declare bad int;
begin
  select count(*) into bad from public.learning_programs p join p1_before b using (id)
   where not (pg_temp.only_ids_added(b.assessments,p.assessments)
          and pg_temp.only_ids_added(b.evaluation_config,p.evaluation_config)
          and pg_temp.only_ids_added(b.components,p.components))
      or md5((to_jsonb(p) - 'assessments' - 'evaluation_config' - 'components')::text) <> b.rest;
  if bad > 0 or (select count(*) from public.learning_programs) <> (select count(*) from p1_before) then
    raise exception 'STOPPED, nothing changed: % program(s) would change beyond adding missing ids.',bad;
  end if;
end $check$;

revoke all on function public.lp_keep_item_ids(jsonb,jsonb,text,text[],text[]) from public, anon, authenticated;
revoke all on function public.lp_keep_config_ids(jsonb,jsonb) from public, anon, authenticated;
revoke all on function public.lp_keep_phase_ids(jsonb,jsonb) from public, anon, authenticated;

commit;
