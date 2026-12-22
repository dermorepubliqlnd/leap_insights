-- ROLLBACK for 20261222140000_setup_mode_updates_upcoming_sessions
-- Removes the update and puts the four session rules back exactly as they were. Sessions already
-- refreshed keep the design they have.
begin;
set local lock_timeout = '5s';
drop trigger if exists trg_lp_zzz_setup_sync_sessions on public.learning_programs;
drop function if exists public.lp_setup_sync_sessions();

create or replace function public.apply_learning_program_session_snapshot()
returns trigger
language plpgsql
set search_path = 'pg_catalog', 'public'
as $$
declare
  program_row public.learning_programs%rowtype;
begin
  if tg_op = 'INSERT' and new.program_link_origin = 'program_selection' then
    select * into program_row
    from public.learning_programs
    where id = new.program_id;

    if not found or program_row.status <> 'active' then
      raise exception 'Select an active Learning Program.' using errcode = '23514';
    end if;

    if program_row.duration_minutes is null or program_row.duration_minutes <= 0 then
      raise exception 'The Learning Program needs a valid agenda duration before a session can be created.'
        using errcode = '23514';
    end if;

    -- Batch numbering is intentionally NOT handled here.
    -- private.enforce_program_selected_batch is the single authoritative allocator and uses
    -- program family + delivery year + mapped historical baseline.

    new.training_program := program_row.title;
    new.duration_hours := program_row.duration_minutes::numeric/60;
    new.duration_basis := 'total';
    select c.name into new.category
    from public.categories c
    where c.id = program_row.category_id;

    new.assessment_names :=
      case
        when coalesce((program_row.evaluation_config->'l2'->>'enabled')::boolean,false)
          then program_row.assessments
        else '[]'::jsonb
      end;

  elsif tg_op = 'UPDATE'
    and old.program_link_origin = 'program_selection'
    and new.program_id is not distinct from old.program_id then

    new.training_program := old.training_program;
    new.duration_hours := old.duration_hours;
    new.duration_basis := old.duration_basis;
    new.category := old.category;
    new.delivery_type := old.delivery_type;

    -- Do not overwrite batch_no here. The dedicated batch allocator owns it.
  end if;

  return new;
end;
$$;

create or replace function public.snapshot_learning_program_delivery_plan() returns trigger language plpgsql set search_path = pg_catalog, public as $$
declare p public.learning_programs%rowtype;
declare plan jsonb;
begin
 if tg_op='INSERT' and new.program_link_origin='program_selection' then
   select * into p from public.learning_programs where id=new.program_id;
   if not found or p.status<>'active' then raise exception 'Select an active Learning Program.' using errcode='23514'; end if;
   if p.delivery_parts>1 then
     if jsonb_typeof(p.agenda)<>'array' or jsonb_array_length(p.agenda)=0 or exists(select 1 from jsonb_array_elements(p.agenda) a where coalesce(a->>'part','') !~ '^[1-9][0-9]*$' or (a->>'part')::int>p.delivery_parts or coalesce(a->>'duration','') !~ '^[1-9][0-9]*$') then
       raise exception 'The program agenda needs a valid part and duration for every topic.' using errcode='23514';
     end if;
     select jsonb_agg(jsonb_build_object('part',n,'minutes',coalesce((select sum((a->>'duration')::integer) from jsonb_array_elements(p.agenda) a where (a->>'part')::integer=n),0)) order by n) into plan from generate_series(1,p.delivery_parts) n;
     if exists(select 1 from jsonb_array_elements(plan) x where (x->>'minutes')::int<=0) then raise exception 'Each delivery part needs at least one agenda item.' using errcode='23514'; end if;
   else
     plan:=jsonb_build_array(jsonb_build_object('part',1,'minutes',p.duration_minutes));
   end if;
   new.delivery_plan:=plan;
   new.delivery_part_dates:='[]'::jsonb;
 elsif tg_op='UPDATE' and old.program_link_origin='program_selection' and new.program_id is not distinct from old.program_id then
   new.delivery_plan:=old.delivery_plan;
 end if;
 return new;
end $$;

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

create or replace function public.validate_learning_program_delivery_dates() returns trigger language plpgsql set search_path=pg_catalog,public as $$
declare date_count integer;
begin
 if new.program_link_origin='program_selection' and jsonb_array_length(new.delivery_plan)>0 then
   if tg_op='UPDATE' and old.program_link_origin='program_selection' and new.program_id is not distinct from old.program_id then
     new.checklist_template_id:=old.checklist_template_id;
     new.assessment_names:=old.assessment_names;
   end if;
   if (select sum((x->>'minutes')::numeric) from jsonb_array_elements(new.delivery_plan) x)<>round(new.duration_hours*60) then raise exception 'Delivery parts must equal the agenda total.' using errcode='23514'; end if;
   if jsonb_typeof(new.delivery_part_dates)<>'array' then raise exception 'Delivery part dates must be an array.' using errcode='23514'; end if;
   date_count:=jsonb_array_length(new.delivery_part_dates);
   if date_count<>0 then
     if date_count<>jsonb_array_length(new.delivery_plan) or exists(select 1 from jsonb_array_elements(new.delivery_part_dates) with ordinality x(value,i) where coalesce(x.value->>'date','') !~ '^\d{4}-\d{2}-\d{2}$' or (x.value->>'part')::integer<>x.i) or (select count(distinct x->>'date') from jsonb_array_elements(new.delivery_part_dates) x)<>date_count then
       raise exception 'Assign one distinct date to every delivery part.' using errcode='23514';
     end if;
     if new.date_mode<>'specific' or new.session_dates is null or cardinality(new.session_dates)<>date_count or exists(select 1 from jsonb_array_elements(new.delivery_part_dates) x where not (x->>'date')::date=any(new.session_dates)) then raise exception 'Session dates must match the delivery part dates.' using errcode='23514'; end if;
   end if;
 end if;
 return new;
end $$;

commit;
