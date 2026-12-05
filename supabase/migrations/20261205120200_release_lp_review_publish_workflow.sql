-- 20261205120200_release_lp_review_publish_workflow
-- What:  RELEASE to Live of 20261119090000_lp_review_publish_workflow.
--        Submit for Review and approver-only publishing now apply on Live, and a compliance rule is locked while its family has a draft in review.
--        Function and policy bodies are copied VERBATIM from the migration above; the only change
--        is removal of the preview gate, so Live follows the same rules Preview has been using.
-- Why:   Validated on Preview since 19 Nov. Pre-flight 5 Dec: two active approvers and one affected draft (the owner's own test). Self-approval stays allowed - decision 8 softened 5 Dec.
-- Date:  2026-12-05 - Approved by: Sandra Barlao ("can you do these SQL edits for me")
--        APPLIED 2026-12-05 to the production project. Verified afterwards: pg_get_functiondef
--        and pg_policies show no is_preview_request left in any of the five functions or three
--        policies -- all read "enforced everywhere".
-- Rollback: supabase/rollback/20261205120200_release_lp_review_publish_workflow_ROLLBACK.sql

begin;
set local lock_timeout = '5s';

create or replace function public.lp_review_guard()
returns trigger language plpgsql security definer set search_path = '' as $$
declare issue text; strip text[] := array['updated_at','updated_by'];
begin
  if coalesce(current_setting('leap.lp_review', true), '') = '1' then return new; end if;   -- RPC path
  if auth.uid() is null then return new; end if;                                         -- SQL editor only
  if tg_op = 'INSERT' then
    if new.status <> 'draft' and not public.lp_can_approve() then
      raise exception 'A new program starts as a draft and is published by an approver.' using errcode = '42501';
    end if;
    new.review_status := null; new.review_submitted_at := null; new.review_submitted_by := null; new.review_note := null;
    new.review_decided_at := null; new.review_decided_by := null; new.review_self_approved := false;
    return new;
  end if;
  if old.status = 'draft' and new.status = 'active' then                                    -- publishing
    if not public.lp_can_approve() then
      raise exception 'Submit this program for review. A program approver publishes it.' using errcode = '42501';
    end if;
    issue := public.lp_publish_issue(new);
    if issue is not null then raise exception 'Not ready to publish: %', issue using errcode = '23514'; end if;
    new.review_self_approved := old.review_status is distinct from 'pending';
    new.review_status := 'approved'; new.review_decided_at := now(); new.review_decided_by := auth.uid();
    new.review_note := null;
    return new;
  end if;
  if row(new.review_status, new.review_submitted_at, new.review_submitted_by, new.review_note, new.review_decided_at, new.review_decided_by, new.review_self_approved)
     is distinct from
     row(old.review_status, old.review_submitted_at, old.review_submitted_by, old.review_note, old.review_decided_at, old.review_decided_by, old.review_self_approved) then
    raise exception 'Review status changes only through Submit, Withdraw, Return or Publish.' using errcode = '42501';
  end if;
  if old.status = 'draft' and old.review_status = 'pending' and (to_jsonb(new) - strip) <> (to_jsonb(old) - strip) then
    raise exception 'This program is in review and cannot be edited. Withdraw it first, or ask the approver to return it.' using errcode = '23514';
  end if;
  return new;
end;
$$;

create or replace function public.lp_req_review_lock()
returns trigger language plpgsql security definer set search_path = '' as $$
declare fam text := coalesce(new.program_family_id, old.program_family_id);
begin
  if coalesce(current_setting('leap.lp_req_approve', true), '') = '1' then return coalesce(new, old); end if;
  if auth.uid() is null then return coalesce(new, old); end if;
  if exists (select 1 from public.learning_programs lp
              where coalesce(lp.program_family_id, lp.id) = fam and lp.status = 'draft' and lp.review_status = 'pending') then
    raise exception 'This program is in review, so its compliance requirement is locked. Withdraw it first, or ask the approver to return it.' using errcode = '23514';
  end if;
  return coalesce(new, old);
end;
$$;

commit;
