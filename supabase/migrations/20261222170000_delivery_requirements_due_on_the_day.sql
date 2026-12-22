-- 20261222170000_delivery_requirements_due_on_the_day
-- What:  Two corrections to what LEAP requires before a trainer-led ILT session can be marked
--        Delivery Complete (trainer_checklist_private.require_finalized_records):
--   (a) An L2 item planned AFTER the training (a retention test, phase "post") no longer needs a score
--       on training day. Pre-tests and session-day tests are still required, as before.
--   (b) A session with an APPROVED recording exemption no longer needs a recording link. Before this,
--       the exemption could only be requested in the Training Report, which opens only after delivery
--       is complete, so a session without a recording could not go forward.
-- Why:   Sandra, 22 Dec 2026: some details are "already required but not due yet"; "ok please fix".
-- Not changed: attendance, department, the schedule, session-day scores, who may approve an exemption
--        (still enforced by the training report rules), and every existing record.
-- Scope: SHARED DATABASE. It only removes two wrong refusals. Live's own screens keep asking for both
--        until v5.69 is released there.
-- Date:  2026-12-22 - Approval and applied status: docs/STATUS.md.
-- Rollback: 20261222170000_delivery_requirements_due_on_the_day_ROLLBACK.sql

begin;
set local lock_timeout = '5s';

do $guard$
begin
  if (select md5(regexp_replace(prosrc,'\s+','','g')) from pg_proc where oid='trainer_checklist_private.require_finalized_records(public.training_sessions)'::regprocedure) is distinct from '727c55923c8f9fc427e05576e06cfe83' then
    raise exception 'STOPPED, nothing changed: require_finalized_records is not the version this file expects.';
  end if;
end $guard$;

create or replace function trainer_checklist_private.require_finalized_records(s public.training_sessions)
returns void language plpgsql stable set search_path = '' as $$
declare
  delivery_days date[];
  assessments jsonb := coalesce(s.assessment_names,'[]');
begin
  if s.program_link_origin = 'program_selection' and jsonb_array_length(coalesce(s.delivery_part_dates,'[]'))>0 then
    select array_agg((d->>'date')::date) into delivery_days from jsonb_array_elements(s.delivery_part_dates) d where nullif(d->>'date','') is not null;
  elsif s.date_mode='specific' then
    delivery_days := s.session_dates;
  else
    select array_agg(s.training_date+n) into delivery_days from generate_series(0,greatest(0,coalesce(s.end_date,s.training_date)-s.training_date)) n;
  end if;
  if coalesce(cardinality(delivery_days),0)=0 then raise exception 'Confirm the session schedule first.'; end if;
  if not exists(select 1 from public.session_participants r where r.session_id=s.id)
    or exists(
      select 1 from public.session_participants r where r.session_id=s.id and (
        nullif(btrim(r.department_id),'') is null or
        (cardinality(delivery_days)=1 and coalesce(r.attendance_status,'pending')='pending') or
        (cardinality(delivery_days)>1 and exists(select 1 from unnest(delivery_days) d where coalesce(r.attendance_by_day->>d::text,'pending')='pending'))
      )
    ) then raise exception 'Finalize attendance for every participant first.'; end if;
  if jsonb_array_length(assessments)=0 and s.assessment_type is not null and s.assessment_type<>'None' then
    assessments := jsonb_build_array(jsonb_build_object('name','Assessment',
      'pre',s.assessment_type in ('Pre-test only','Pre & Post'),'post',s.assessment_type in ('Post-test only','Pre & Post')));
  end if;
  if exists(
    select 1 from public.session_participants r cross join jsonb_array_elements(assessments) a
    where r.session_id=s.id
      and case when cardinality(delivery_days)=1 then r.attendance_status is distinct from 'absent'
        else exists(select 1 from unnest(delivery_days) d where (r.attendance_by_day->>d::text) is distinct from 'absent') end
      and ((a->>'pre'='true' and nullif(r.pre_test_scores->>(a->>'name'),'') is null)
        or (a->>'post'='true' and not (coalesce(a->>'retention','')='true' and coalesce(a->>'phase','')='post')
          and nullif(r.post_test_scores->>(a->>'name'),'') is null))
  ) then raise exception 'Save all required L2 scores first.'; end if;
  if nullif(btrim(s.recording_link),'') is null and not exists(
    select 1 from public.training_reports t where t.session_id=s.id and t.content #>> '{recordingExemption,status}'='approved') then raise exception 'Add the session recording link first.'; end if;
end $$;

commit;
