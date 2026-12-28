-- 20261228040000_session_details_lock
-- What:  Once delivery is marked complete, the database refuses changes to a session's details (title, dates, times,
--        facilitators, venue, delivery method, hours, batch and the other set-up fields), the same rule the app has shown
--        since v5.128. They stay locked if delivery is reopened, because reopening is for attendance and scores.
--        A supervisor above the facilitator, or an admin, can still correct them, with a reason. The last reason is kept on
--        the session in details_correction {reason, at, by}; the app also writes every correction to the audit log.
-- Why:   Sandra, 28 Dec 2026 ("enforce session details lock in the database"). Until now only the screen stopped it.
-- Not affected: recording link, session notes, checklist, attendance, scores, L3 and L4 results, the training report,
--        marking delivery complete and reopening it. No existing record is changed. Work done in the SQL Editor is not
--        checked. The rules for historical sessions before 1 Oct 2026 are separate and stay as they are.
-- Scope: SHARED DATABASE (Live and Preview). Adds one empty column, one function and one trigger.
-- Date:  2026-12-28. Approved by Sandra Barlao. Applied status: docs/STATUS.md.
-- Release: needs the app that sends the reason (v5.135). Rollback: 20261228040000_session_details_lock_ROLLBACK.sql
begin;
set local lock_timeout = '5s';

alter table public.training_sessions add column if not exists details_correction jsonb;
comment on column public.training_sessions.details_correction is
  'Last correction made after delivery was marked complete: {reason, at, by}. at and by are set by the database.';

create or replace function private.lock_delivered_session_details()
returns trigger language plpgsql security definer set search_path = '' as $$
declare
  -- set-up details only; everything else on a session stays open after delivery
  fields constant text[] := array['training_program','delivery_type','training_date','end_date','date_mode','session_dates',
    'delivery_part_dates','trainer_id','guest_trainer_name','co_facilitator_id','co_facilitator_guest_name','facilitator_name',
    'training_provider','owner_id','ld_owner_id','venue_id','venue_other_name','modality_id','audience','expected_participants',
    'duration','duration_hours','batch_no','category','description','assessment_names','is_mandatory','checklist_template_id',
    'training_classification','rica_ticket','training_bond_months','training_bond_end_date','l3_required','l3_methods'];
  me uuid := auth.uid();
  o jsonb; n jsonb; changed boolean; own uuid[]; may boolean; why text;
begin
  if me is null then return new; end if;                       -- SQL Editor and scheduled work
  if tg_op = 'INSERT' then new.details_correction := null; return new; end if;
  why := nullif(btrim(new.details_correction->>'reason'),'');
  if not (old.status = 'completed' or (old.delivery_finalized_at is not null and old.status is distinct from 'cancelled')) then
    new.details_correction := old.details_correction; return new;
  end if;
  o := to_jsonb(old); n := to_jsonb(new);
  select bool_or(nullif(nullif(o->f,'null'::jsonb),'""'::jsonb) is distinct from nullif(nullif(n->f,'null'::jsonb),'""'::jsonb))
    into changed from unnest(fields) f;
  -- marking complete and reopening are allowed; cancelling or returning to tentative is a correction
  changed := changed or (new.status is distinct from old.status and coalesce(new.status,'') not in ('completed','scheduled'));
  if not changed then new.details_correction := old.details_correction; return new; end if;

  own := array_remove(case old.delivery_type
           when 'Self-led' then array[old.owner_id]
           when 'External' then array[old.created_by]
           else array[old.trainer_id, old.co_facilitator_id] end, null);
  may := public.is_admin()
      or (not (me = any(own)) and exists (select 1 from unnest(own) x where public.is_in_my_downline(x)));
  if not coalesce(may,false) then
    raise exception 'Session details are locked because delivery is complete. Ask your supervisor to correct them.' using errcode = '42501';
  end if;
  if why is null or new.details_correction is not distinct from old.details_correction then
    raise exception 'Enter the reason for the correction. If LEAP did not ask for one, refresh the page (Ctrl+Shift+R) and try again.' using errcode = '23514';
  end if;
  new.details_correction := jsonb_build_object('reason', why, 'at', now(), 'by', me);
  return new;
end $$;
revoke all on function private.lock_delivered_session_details() from public;

drop trigger if exists trg_lock_delivered_session_details on public.training_sessions;
create trigger trg_lock_delivered_session_details before insert or update on public.training_sessions
  for each row execute function private.lock_delivered_session_details();

commit;
