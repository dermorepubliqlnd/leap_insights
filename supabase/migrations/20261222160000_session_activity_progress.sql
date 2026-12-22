-- 20261222160000_session_activity_progress
-- What:  One new table, session_activity_progress: for each batch, which pre- and post-training
--        activities are done, when, by whom, and any date adjusted for that batch only.
-- Why:   Sandra, 22 Dec 2026 (P3): track each batch before, during and after training.
-- Rules enforced here: only people who may edit the session can write; nothing on tentative or
--        cancelled sessions; the activity must belong to that session's own design; no completion date
--        in the future; "not needed" requires a reason; who and when are stamped by the database.
--        Rows are never deleted by the app. Every change is written to the audit log.
-- Scope: SHARED DATABASE, additive. No existing table, record, rule or function is changed, and Live
--        does not read this table. The table starts empty.
-- Date:  2026-12-22 - Approval and applied status: docs/STATUS.md.
-- Rollback: 20261222160000_session_activity_progress_ROLLBACK.sql

begin;
set local lock_timeout = '5s';

create table public.session_activity_progress (
  id             text primary key default gen_random_uuid()::text,
  session_id     text not null references public.training_sessions(id) on delete cascade,
  activity_key   text not null check (activity_key ~ '^(act|l2):.{1,120}$'),
  activity_title text not null default '',
  state          text not null default 'open' check (state in ('open','done','not_needed')),
  done_on        date,
  note           text not null default '' check (length(note) <= 500),
  planned_date   date,   -- date chosen for this batch; empty = the program's own timing
  planned_anchor date,   -- training date it was chosen against, so it moves if the training moves
  marked_by      uuid references public.profiles(id) on delete set null,
  marked_at      timestamptz,
  created_at     timestamptz not null default now(),
  updated_at     timestamptz not null default now(),
  updated_by     uuid references public.profiles(id) on delete set null,
  constraint sap_one_per_activity unique (session_id, activity_key),
  constraint sap_done_has_date check ((state = 'done') = (done_on is not null)),
  constraint sap_reason check (state <> 'not_needed' or btrim(note) <> ''),
  constraint sap_planned_pair check ((planned_date is null) = (planned_anchor is null))
);

create function public.session_activity_progress_guard()
returns trigger language plpgsql security definer set search_path = '' as $fn$
declare s record;
begin
  if tg_op = 'UPDATE' and auth.uid() is null then return new; end if;  -- a removed user clearing marked_by
  if tg_op = 'UPDATE' and (new.id, new.session_id, new.activity_key) is distinct from (old.id, old.session_id, old.activity_key) then
    raise exception 'An activity record cannot be moved to another activity or session.' using errcode = '23514';
  end if;
  select t.code, t.status, t.program_info_snapshot as snap, t.evaluation_plan as plan, t.assessment_names as l2
    into s from public.training_sessions t where t.id = new.session_id;
  if s.status not in ('scheduled','completed') then
    raise exception 'Activities can be tracked once the session is scheduled.' using errcode = '23514';
  end if;
  if not exists (
    select 1 from jsonb_path_query(coalesce(s.snap->'components','[]'::jsonb),'$[*].pre[*]') x where new.activity_key = 'act:' || (x->>'id')
    union all
    select 1 from jsonb_path_query(coalesce(s.snap->'components','[]'::jsonb),'$[*].post[*]') x where new.activity_key = 'act:' || (x->>'id')
    union all
    select 1 from jsonb_path_query(coalesce(s.l2,'[]'::jsonb),'$[*]') x where new.activity_key = 'l2:' || (x->>'seriesId')
  ) then
    raise exception 'This activity is not part of the session''s training plan.' using errcode = '23514';
  end if;
  if new.done_on > (now() at time zone 'Asia/Manila')::date then
    raise exception 'The completion date cannot be in the future.' using errcode = '23514';
  end if;
  new.updated_at := now(); new.updated_by := auth.uid();
  if tg_op = 'INSERT' then
    new.created_at := now(); new.marked_by := null; new.marked_at := null;
    if new.state <> 'open' then new.marked_by := auth.uid(); new.marked_at := now(); end if;
  elsif new.state = 'open' then new.marked_by := null; new.marked_at := null;
  elsif (new.state, new.done_on) is distinct from (old.state, old.done_on) then new.marked_by := auth.uid(); new.marked_at := now();
  else new.marked_by := old.marked_by; new.marked_at := old.marked_at;
  end if;
  return new;
end $fn$;
revoke all on function public.session_activity_progress_guard() from public, anon, authenticated;

create function public.session_activity_progress_log()
returns trigger language plpgsql security definer set search_path = '' as $fn$
declare what text; code text;
begin
  if auth.uid() is null then return null; end if;
  select t.code into code from public.training_sessions t where t.id = new.session_id;
  what := case new.state when 'done' then 'done on ' || new.done_on when 'not_needed' then 'not needed' else 'open' end
       || case when new.planned_date is not null then ', planned ' || new.planned_date else '' end
       || case when btrim(new.note) <> '' then ' (' || new.note || ')' else '' end;
  insert into public.audit_log(actor_id,action,module,entity_id,summary)
    values (auth.uid(),'update','Training Session',new.session_id,left(format('%s: "%s" set to %s',coalesce(code,new.session_id),new.activity_title,what),700));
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
