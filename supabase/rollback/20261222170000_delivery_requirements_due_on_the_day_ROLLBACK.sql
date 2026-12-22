-- Undo 20261222170000: puts back the delivery check exactly as it was on 27 Nov 2026.
-- Sessions completed in the meantime stay completed.
begin;
set local lock_timeout = '5s';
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
        or (a->>'post'='true' and nullif(r.post_test_scores->>(a->>'name'),'') is null))
  ) then raise exception 'Save all required L2 scores first.'; end if;
  if nullif(btrim(s.recording_link),'') is null then raise exception 'Add the session recording link first.'; end if;
end $$;
commit;
