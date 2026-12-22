-- Puts back the function body that 20261205120000 left in place.
begin;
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
revoke all on function public.training_reports_guard() from public, anon, authenticated;
commit;
