-- 20261222180000_session_follow_through
-- What:  One new table, session_activity_progress. It records what happened after (and before) one batch:
--   * a LEARNER row per participant and activity: complete or not, date, note, and the L3 rating;
--   * one row marking a participant inactive for the rest of that batch's activities;
--   * a BATCH row per activity: a date changed for that batch, pre-work done, or "not needed".
--        L2 scores stay where they are today (session_participants.retention_test_scores).
-- Why:   Sandra, 22 Dec 2026: "if there were 5 learners and 30th day L2 is needed, then all 5 should show
--        ... option to mark if inactive or complete plus score"; L3 rated per learner ("ok").
-- Replaces 20261222160000_session_activity_progress, which was never applied and must not be.
-- Rules enforced here: only people who may edit the session can write; the activity and the participant
--        must belong to that session; learner rows open once delivery is complete; no future dates; an L3
--        item needs a rating and cannot be completed before its due date; "not needed" needs a reason;
--        who and when are stamped here; every change is written to the audit log; the app cannot delete rows.
-- Scope: SHARED DATABASE, additive. No existing table, record, rule or function is changed, and Live does
--        not read this table. It starts empty.
-- Date:  2026-12-22 - Approval and applied status: docs/STATUS.md.
-- Rollback: 20261222180000_session_follow_through_ROLLBACK.sql

begin;
set local lock_timeout = '5s';

create table public.session_activity_progress (
  id             text primary key default gen_random_uuid()::text,
  session_id     text not null references public.training_sessions(id) on delete cascade,
  participant_id text references public.session_participants(id) on delete cascade,  -- empty = the whole batch
  activity_key   text not null check (activity_key = 'learner' or activity_key ~ '^(act|l2|l3):.{1,120}$'),
  activity_title text not null default '',
  state          text not null default 'open' check (state in ('open','done','not_needed','inactive')),
  done_on        date,
  rating         text check (rating in ('Significantly Improved','Improved','No Change','Declined')),
  note           text not null default '' check (length(note) <= 1000),
  planned_date   date,   -- batch rows: the date chosen for this batch; empty = the program's own timing
  planned_anchor date,   -- training date it was chosen against, so it moves if the training moves
  marked_by      uuid references public.profiles(id) on delete set null,
  marked_at      timestamptz,
  created_at     timestamptz not null default now(),
  updated_at     timestamptz not null default now(),
  updated_by     uuid references public.profiles(id) on delete set null,
  constraint sap_dated check ((state in ('done','inactive')) = (done_on is not null)),
  constraint sap_reason check (state <> 'not_needed' or btrim(note) <> ''),
  constraint sap_planned_pair check ((planned_date is null) = (planned_anchor is null)),
  constraint sap_learner_row check ((activity_key = 'learner') = (state = 'inactive') or (activity_key = 'learner' and state = 'open')),
  constraint sap_learner_who check (activity_key <> 'learner' or participant_id is not null),
  constraint sap_batch_only check (participant_id is null or (state <> 'not_needed' and planned_date is null)),
  constraint sap_l3_learner check (activity_key not like 'l3:%' or participant_id is not null),
  constraint sap_rating check (rating is null or activity_key like 'l3:%'),
  constraint sap_l3_rated check (activity_key not like 'l3:%' or state <> 'done' or rating is not null)
);
create unique index sap_one_batch_row on public.session_activity_progress(session_id, activity_key) where participant_id is null;
create unique index sap_one_learner_row on public.session_activity_progress(session_id, activity_key, participant_id) where participant_id is not null;
create index sap_participant on public.session_activity_progress(participant_id) where participant_id is not null;

create function public.session_activity_progress_guard()
returns trigger language plpgsql security definer set search_path = '' as $fn$
declare s record; due text;
begin
  if tg_op = 'UPDATE' and auth.uid() is null then return new; end if;  -- a removed user clearing marked_by
  if tg_op = 'UPDATE' and (new.id, new.session_id, new.activity_key, new.participant_id) is distinct from (old.id, old.session_id, old.activity_key, old.participant_id) then
    raise exception 'A follow-through record cannot be moved to another activity, learner or session.' using errcode = '23514';
  end if;
  select t.status, t.program_info_snapshot as snap, t.assessment_names as l2, t.l3_followups as l3
    into s from public.training_sessions t where t.id = new.session_id;
  if s.status not in ('scheduled','completed') then
    raise exception 'Activities can be tracked once the session is scheduled.' using errcode = '23514';
  end if;
  if new.participant_id is not null then
    if s.status <> 'completed' then
      raise exception 'Learner follow-through opens once delivery is complete.' using errcode = '23514';
    end if;
    if not exists (select 1 from public.session_participants p where p.id = new.participant_id and p.session_id = new.session_id) then
      raise exception 'This learner is not on the session''s roster.' using errcode = '23514';
    end if;
  end if;
  if new.activity_key <> 'learner' and not exists (
    select 1 from jsonb_path_query(coalesce(s.snap->'components','[]'::jsonb),'$[*].pre[*]') x where new.participant_id is null and new.activity_key = 'act:' || (x->>'id')
    union all
    select 1 from jsonb_path_query(coalesce(s.snap->'components','[]'::jsonb),'$[*].post[*]') x where new.activity_key = 'act:' || (x->>'id')
    union all
    select 1 from jsonb_path_query(coalesce(s.l2,'[]'::jsonb),'$[*]') x where new.activity_key = 'l2:' || (x->>'seriesId')
    union all
    select 1 from jsonb_path_query(coalesce(s.l3,'[]'::jsonb),'$[*]') x where new.activity_key = 'l3:' || (x->>'seriesId')
  ) then
    raise exception 'This activity is not part of the session''s training plan.' using errcode = '23514';
  end if;
  if new.done_on > (now() at time zone 'Asia/Manila')::date then
    raise exception 'The date cannot be in the future.' using errcode = '23514';
  end if;
  if new.activity_key like 'l3:%' and new.state = 'done' then
    select x->>'dueDate' into due from jsonb_path_query(s.l3,'$[*]') x where new.activity_key = 'l3:' || (x->>'seriesId') limit 1;
    if due ~ '^\d{4}-\d{2}-\d{2}$' and due::date > (now() at time zone 'Asia/Manila')::date then
      raise exception 'L3 can be completed on or after its due date. Save the evidence for now.' using errcode = '23514';
    end if;
  end if;
  new.updated_at := now(); new.updated_by := auth.uid();
  if tg_op = 'INSERT' then
    new.created_at := now(); new.marked_by := null; new.marked_at := null;
    if new.state <> 'open' then new.marked_by := auth.uid(); new.marked_at := now(); end if;
  elsif new.state = 'open' then new.marked_by := null; new.marked_at := null;
  elsif (new.state, new.done_on, new.rating) is distinct from (old.state, old.done_on, old.rating) then new.marked_by := auth.uid(); new.marked_at := now();
  else new.marked_by := old.marked_by; new.marked_at := old.marked_at;
  end if;
  return new;
end $fn$;
revoke all on function public.session_activity_progress_guard() from public, anon, authenticated;

create function public.session_activity_progress_log()
returns trigger language plpgsql security definer set search_path = '' as $fn$
declare what text; code text; who text;
begin
  if auth.uid() is null then return null; end if;
  select t.code into code from public.training_sessions t where t.id = new.session_id;
  if new.participant_id is not null then
    select coalesce(nullif(btrim(coalesce(u.first_name,'') || ' ' || coalesce(u.last_name,'')),''), p.external_name, 'Learner') into who
      from public.session_participants p left join public.profiles u on u.id = p.profile_id where p.id = new.participant_id;
  end if;
  what := case new.state when 'done' then 'complete on ' || new.done_on when 'not_needed' then 'not needed' when 'inactive' then 'inactive from ' || new.done_on
            else case when new.activity_key = 'learner' then 'active again' else 'open' end end
       || case when new.rating is not null then ', rated ' || new.rating else '' end
       || case when new.planned_date is not null then ', planned ' || new.planned_date else '' end
       || case when btrim(new.note) <> '' then ' (' || new.note || ')' else '' end;
  insert into public.audit_log(actor_id,action,module,entity_id,summary)
    values (auth.uid(),'update','Training Session',new.session_id,left(
      case when new.activity_key = 'learner' then format('%s: %s marked %s',coalesce(code,new.session_id),who,what)
           else format('%s: "%s"%s set to %s',coalesce(code,new.session_id),new.activity_title,coalesce(' for ' || who,''),what) end,700));
  return null;
end $fn$;
revoke all on function public.session_activity_progress_log() from public, anon, authenticated;

create trigger trg_session_activity_progress_guard before insert or update on public.session_activity_progress
  for each row execute function public.session_activity_progress_guard();
create trigger trg_session_activity_progress_log after insert or update on public.session_activity_progress
  for each row execute function public.session_activity_progress_log();

alter table public.session_activity_progress enable row level security;
create policy sap_select on public.session_activity_progress for select to authenticated using (true);
create policy sap_insert on public.session_activity_progress for insert to authenticated
  with check (exists (select 1 from public.training_sessions t where t.id = session_id
              and public.can_edit_training_session(t.trainer_id, t.co_facilitator_id, t.created_by)));
create policy sap_update on public.session_activity_progress for update to authenticated
  using (exists (select 1 from public.training_sessions t where t.id = session_id
              and public.can_edit_training_session(t.trainer_id, t.co_facilitator_id, t.created_by)))
  with check (exists (select 1 from public.training_sessions t where t.id = session_id
              and public.can_edit_training_session(t.trainer_id, t.co_facilitator_id, t.created_by)));
revoke all on public.session_activity_progress from public, anon, authenticated;
grant select, insert, update on public.session_activity_progress to authenticated;

commit;
notify pgrst, 'reload schema';
