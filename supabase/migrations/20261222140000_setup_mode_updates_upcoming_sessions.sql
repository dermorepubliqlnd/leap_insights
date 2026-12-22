-- 20261222140000_setup_mode_updates_upcoming_sessions
-- What:  While Setup Mode is on, saving a published program also refreshes the design copy on its
--        UPCOMING sessions, so corrections reach sessions already booked on that version.
--        Refreshed: activities, objectives, agenda, assessments, evaluations and their due dates,
--        resources, audience, title, duration and calculated end times.
-- Why:   Sandra, 22 Dec 2026: LEAP should pick up program edits by itself during setup, instead of a
--        manual copy after each round of edits.
-- Never touched: completed or cancelled sessions; sessions today or in the past; sessions with
--        attendance, scores, follow-up results or a training report already recorded; sessions
--        mapped from history; and sessions whose dates no longer fit the number of delivery parts.
--        The date, start time, facilitator, venue, session audience, checklist and batch stay as booked.
-- Setup Mode off: nothing changes. Booked sessions keep their copy, as decided on 18 Dec.
-- How:   four existing session rules put the old copy back on every update. Each gets one added test
--        so this update alone can pass; the rest of each rule is copied unchanged.
-- Safety: a session that cannot be refreshed is skipped and logged. It never blocks the program save.
-- Scope: SHARED DATABASE (Live and Preview).
-- Date:  2026-12-22 - Approved by: Sandra Barlao ("yep", 22 Dec 2026). Applied status: docs/STATUS.md.
-- Rollback: 20261222140000_setup_mode_updates_upcoming_sessions_ROLLBACK.sql

begin;
set local lock_timeout = '5s';

do $guard$
begin
  if (select md5(regexp_replace(prosrc,'\s+','','g')) from pg_proc where oid='public.apply_learning_program_session_snapshot()'::regprocedure) is distinct from 'f4aa3257bc4e8fd090498398e17867a9' then raise exception 'STOPPED, nothing changed: apply_learning_program_session_snapshot is not the version this file expects.'; end if;
  if (select md5(regexp_replace(prosrc,'\s+','','g')) from pg_proc where oid='public.snapshot_learning_program_delivery_plan()'::regprocedure) is distinct from '0e16d8ed84c94a0d8aace44647db2906' then raise exception 'STOPPED, nothing changed: snapshot_learning_program_delivery_plan is not the version this file expects.'; end if;
  if (select md5(regexp_replace(prosrc,'\s+','','g')) from pg_proc where oid='public.snapshot_selected_program_information()'::regprocedure) is distinct from 'cee4ca25913d5160f2f0e5cd2688493a' then raise exception 'STOPPED, nothing changed: snapshot_selected_program_information is not the version this file expects.'; end if;
  if (select md5(regexp_replace(prosrc,'\s+','','g')) from pg_proc where oid='public.validate_learning_program_delivery_dates()'::regprocedure) is distinct from '4e2b5c5a3ae6414cf1494d65935f9f54' then raise exception 'STOPPED, nothing changed: validate_learning_program_delivery_dates is not the version this file expects.'; end if;
end $guard$;

create or replace function public.apply_learning_program_session_snapshot()
returns trigger
language plpgsql
set search_path = 'pg_catalog', 'public'
as $$
declare
  program_row public.learning_programs%rowtype;
begin
  if (tg_op = 'INSERT' or coalesce(current_setting('leap.design_sync',true),'') = 'rebuild') and new.program_link_origin = 'program_selection' then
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

  elsif tg_op = 'UPDATE' and coalesce(current_setting('leap.design_sync',true),'') = ''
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
 if (tg_op='INSERT' or coalesce(current_setting('leap.design_sync',true),'')='rebuild') and new.program_link_origin='program_selection' then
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
   if tg_op='INSERT' then new.delivery_part_dates:='[]'::jsonb; end if;
 elsif tg_op='UPDATE' and coalesce(current_setting('leap.design_sync',true),'')='' and old.program_link_origin='program_selection' and new.program_id is not distinct from old.program_id then
   new.delivery_plan:=old.delivery_plan;
 end if;
 return new;
end $$;

create or replace function public.snapshot_selected_program_information()
returns trigger language plpgsql set search_path to 'pg_catalog', 'public' as $function$
declare p public.learning_programs%rowtype;
begin
 if (tg_op='INSERT' or coalesce(current_setting('leap.design_sync',true),'')='rebuild') and new.program_link_origin='program_selection' then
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
 elsif tg_op='UPDATE' and coalesce(current_setting('leap.design_sync',true),'')='' and old.program_link_origin='program_selection' and new.program_id is not distinct from old.program_id then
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
   if tg_op='UPDATE' and coalesce(current_setting('leap.design_sync',true),'')='' and old.program_link_origin='program_selection' and new.program_id is not distinct from old.program_id then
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

create or replace function public.lp_setup_sync_sessions()
returns trigger language plpgsql security definer set search_path = '' as $fn$
declare
  r record; today date := (now() at time zone 'Asia/Manila')::date; last_day date; why text;
begin
  if new.status <> 'active' or not public.lp_versioning_paused() then return null; end if;
  for r in
    select s.id, s.code, s.program_info_snapshot as snap, s.delivery_part_dates as part_dates from public.training_sessions s
     where s.program_id = new.id and s.program_link_origin = 'program_selection'
       and s.status in ('tentative','scheduled')
       and (s.training_date is null or s.training_date > today)
       and not exists (select 1 from public.training_reports t where t.session_id = s.id)
       and not exists (select 1 from public.session_participants a where a.session_id = s.id and (
             coalesce(a.attendance_status,'pending') <> 'pending' or coalesce(a.attendance_by_day,'{}'::jsonb) <> '{}'::jsonb
             or a.pre_test_score is not null or a.post_test_score is not null
             or coalesce(a.pre_test_scores,'{}'::jsonb) <> '{}'::jsonb or coalesce(a.post_test_scores,'{}'::jsonb) <> '{}'::jsonb
             or coalesce(a.retention_test_scores,'{}'::jsonb) <> '{}'::jsonb))
       and not exists (select 1 from jsonb_array_elements(case when jsonb_typeof(s.l3_followups)='array' then s.l3_followups else '[]'::jsonb end) x
             where coalesce(x->>'completedAt','') <> '' or coalesce(x->>'rating','') <> '' or coalesce(x->>'evidence','') <> '')
       and not exists (select 1 from jsonb_array_elements(case when jsonb_typeof(s.l4_results)='array' then s.l4_results else '[]'::jsonb end) x
             where coalesce(x->>'completedAt','') <> '' or coalesce(x->>'actual','') <> '')
       -- only when something it carries is different
       and row(s.program_info_snapshot->'components', s.program_info_snapshot->'agenda', s.evaluation_plan, s.program_info_snapshot->'assessments',
               s.program_info_snapshot->'learningResources', s.training_program, s.program_info_snapshot->>'description', s.program_info_snapshot->>'resourceUrl',
               s.program_info_snapshot->'audienceLevelIds', s.program_info_snapshot->'audienceDepartmentIds', s.program_info_snapshot->'audienceAllLevels', s.program_info_snapshot->'audienceAllDepartments',
               s.program_info_snapshot->'contributors', s.program_info_snapshot->>'revision', s.program_info_snapshot->>'deliveryParts')
           is distinct from
           row(new.components, new.agenda, new.evaluation_config, new.assessments,
               new.learning_resources, new.title, new.description, new.resource_url,
               to_jsonb(new.audience_level_ids), to_jsonb(new.audience_department_ids), to_jsonb(new.audience_all_levels), to_jsonb(new.audience_all_departments),
               new.contributors, new.revision::text, new.delivery_parts::text)
     for update of s
  loop
    begin
      if jsonb_array_length(r.part_dates) not in (0, new.delivery_parts) then
        raise exception 'its dates do not match the new number of delivery parts';
      end if;
      -- 1. the session's own rules rebuild its copy, exactly as when a session is created
      perform set_config('leap.design_sync','rebuild',true);
      update public.training_sessions set updated_at = now() where id = r.id;
      -- 2. dates that depend on the schedule
      perform set_config('leap.design_sync','dates',true);
      select coalesce((select max(d) from unnest(s.session_dates) d), s.end_date, s.training_date) into last_day from public.training_sessions s where s.id = r.id;
      update public.training_sessions s set
        delivery_part_dates = coalesce((select jsonb_agg(case when x->>'startTime' ~ '^\d{2}:\d{2}$'
              then x || jsonb_build_object('endTime', to_char((x->>'startTime')::time + ((s.delivery_plan->(i::int-1)->>'minutes')||' minutes')::interval,'HH24:MI')) else x end order by i)
            from jsonb_array_elements(s.delivery_part_dates) with ordinality t(x,i)), '[]'::jsonb),
        l3_followups = coalesce((select jsonb_agg(x || jsonb_build_object('dueDate', case when x->>'timing' = 'baseline' or x->>'daysAfter' = '0' then s.training_date else last_day + coalesce(nullif((x->>'daysAfter')::int,0),60) end) order by i)
            from jsonb_array_elements(s.l3_followups) with ordinality t(x,i)), '[]'::jsonb),
        l4_results = coalesce((select jsonb_agg(x || jsonb_build_object('dueDate', last_day + nullif((x->>'daysAfter')::int,0)) order by i)
            from jsonb_array_elements(s.l4_results) with ordinality t(x,i)), '[]'::jsonb),
        assessment_names = coalesce((select jsonb_agg(case when x->>'retention' = 'true' then x || jsonb_build_object('retentionDueDate', last_day + nullif(nullif(x->>'retentionDays','')::int,0)) else x end order by i)
            from jsonb_array_elements(s.assessment_names) with ordinality t(x,i)), '[]'::jsonb)
       where s.id = r.id;
      update public.training_sessions s set l3_due_date = (select min((x->>'dueDate')::date) from jsonb_array_elements(s.l3_followups) x
              where x->>'timing' is distinct from 'baseline' and coalesce(x->>'daysAfter','') <> '0')
       where s.id = r.id;
      perform set_config('leap.design_sync','',true);
      insert into public.audit_log(action,module,entity_id,summary)
        values ('update','Training Session',r.id,format('Design of %s updated from %s %s while Setup Mode was on',coalesce(r.code,r.id),new.code,new.version));
    exception when others then
      why := sqlerrm;
      perform set_config('leap.design_sync','',true);
      insert into public.audit_log(action,module,entity_id,summary)
        values ('update','Training Session',r.id,left(format('Design of %s was NOT updated from %s %s: %s',coalesce(r.code,r.id),new.code,new.version,why),500));
    end;
  end loop;
  return null;
end $fn$;
revoke all on function public.lp_setup_sync_sessions() from public, anon, authenticated;

drop trigger if exists trg_lp_zzz_setup_sync_sessions on public.learning_programs;
create trigger trg_lp_zzz_setup_sync_sessions after update on public.learning_programs
  for each row execute function public.lp_setup_sync_sessions();

commit;
