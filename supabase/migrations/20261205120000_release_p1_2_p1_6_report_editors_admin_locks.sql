-- 20261205120000_release_p1_2_p1_6_report_editors_admin_locks
-- What:  RELEASE to Live of 20261116090000_p1_2_p1_6_report_editors_admin_locks.
--        Report edit rights, reopen and recording-exemption decision rights, and admin-only checklist templates and L1 targets now apply on Live.
--        Function and policy bodies are copied VERBATIM from the migration above; the only change
--        is removal of the preview gate, so Live follows the same rules Preview has been using.
-- Why:   Validated on Preview since 16 Nov. The 120-day audit found no conflicting edits apart from two September approvals already on record.
-- Date:  2026-12-05 - Approved by: Sandra Barlao ("can you do these SQL edits for me")
--        APPLIED 2026-12-05 to the production project. Verified afterwards: pg_get_functiondef
--        and pg_policies show no is_preview_request left in any of the five functions or three
--        policies -- all read "enforced everywhere".
-- Rollback: supabase/rollback/20261205120000_release_p1_2_p1_6_report_editors_admin_locks_ROLLBACK.sql

begin;
set local lock_timeout = '5s';

create or replace function public.training_reports_guard()
returns trigger
language plpgsql
security definer
set search_path = ''
as $function$
declare
  me uuid := auth.uid();
  adm boolean := coalesce(public.is_admin(), false);
  ex_old text;
  ex_new text;
  ex_req uuid;
  reopen_ok boolean := false;
begin
  if me is null then
    return new;
  end if;

  new.updated_by := me;

  if tg_op = 'UPDATE' then
    -- Reopen decision (pending -> approved / denied)
    if new.reopen_status in ('approved','denied')
       and new.reopen_status is distinct from old.reopen_status then
      if not adm and (new.reopen_requested_by is null
                      or new.reopen_requested_by = me
                      or not public.is_in_my_downline(new.reopen_requested_by)) then
        raise exception 'Only the requester''s supervisor (or an admin) can approve or deny a reopen request.'
          using errcode = '42501';
      end if;
      new.reopen_decided_by := me;
      new.reopen_decided_at := now();
      reopen_ok := (new.reopen_status = 'approved');
    end if;

    -- Recording exemption decision (pending -> approved / denied), stored in content
    ex_old := old.content #>> '{recordingExemption,status}';
    ex_new := new.content #>> '{recordingExemption,status}';
    if ex_new in ('approved','denied') and ex_new is distinct from ex_old then
      ex_req := nullif(new.content #>> '{recordingExemption,requestedBy}', '')::uuid;
      if not adm and (ex_req is null or ex_req = me or not public.is_in_my_downline(ex_req)) then
        raise exception 'Only the requester''s supervisor (or an admin) can approve or deny a recording exemption.'
          using errcode = '42501';
      end if;
      new.content := jsonb_set(jsonb_set(new.content, '{recordingExemption,decidedBy}', to_jsonb(me::text)),
                               '{recordingExemption,decidedAt}', to_jsonb(now()));
    end if;

    -- Unlocking a submitted report
    if old.status = 'submitted' and new.status is distinct from 'submitted' then
      if not (adm or reopen_ok or coalesce((old.content ->> 'manualOverride')::boolean, false)) then
        raise exception 'A submitted report can only be reopened through an approved reopen request (or by an admin).'
          using errcode = '42501';
      end if;
    end if;
  end if;
  return new;
end;
$function$;

drop policy if exists training_reports_write on public.training_reports;
create policy training_reports_write on public.training_reports
  for all to authenticated
  using (auth.role() = 'authenticated' and public.can_edit_training_report(session_id))
  with check (auth.role() = 'authenticated' and public.can_edit_training_report(session_id));

drop policy if exists checklist_templates_write on public.checklist_templates;
create policy checklist_templates_write on public.checklist_templates
  for all using (public.is_admin())
  with check (public.is_admin());

drop policy if exists l1_targets_write on public.l1_targets;
create policy l1_targets_write on public.l1_targets
  for all
  using ((auth.uid() is not null) and public.is_admin())
  with check ((auth.uid() is not null) and public.is_admin());

commit;
