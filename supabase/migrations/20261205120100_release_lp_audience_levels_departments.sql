-- 20261205120100_release_lp_audience_levels_departments
-- What:  RELEASE to Live of 20261118130000_lp_audience_levels_departments.
--        The Target Audience publish check and the admin-only rule for changing an approved compliance audience now apply on Live.
--        Function and policy bodies are copied VERBATIM from the migration above; the only change
--        is removal of the preview gate, so Live follows the same rules Preview has been using.
-- Why:   Validated on Preview since 18 Nov. Pre-flight 5 Dec: one program created on or after 18 Nov and its audience is already set, so nothing is blocked.
-- Date:  2026-12-05 - Approved by: Sandra Barlao ("can you do these SQL edits for me")
--        APPLIED 2026-12-05 to the production project. Verified afterwards: pg_get_functiondef
--        and pg_policies show no is_preview_request left in any of the five functions or three
--        policies -- all read "enforced everywhere".
-- Rollback: supabase/rollback/20261205120100_release_lp_audience_levels_departments_ROLLBACK.sql

begin;
set local lock_timeout = '5s';

create or replace function public.lp_requirements_before()
returns trigger language plpgsql set search_path = '' as $$
declare major boolean; minor boolean; approving boolean := coalesce(current_setting('leap.lp_req_approve', true), '') = '1';
        g public.learning_programs;
begin
  new.updated_at := now();
  new.updated_by := coalesce(auth.uid(), new.updated_by);
  -- v20261118130000: "Who must complete" = the program's target audience.
  if new.scope_source = 'audience' and new.required_type <> 'none' then
    g := public.lp_family_audience(new.program_family_id);
    if g.id is null or g.audience_all_levels is null or g.audience_all_departments is null
       or (not g.audience_all_levels and cardinality(g.audience_level_ids) = 0)
       or (not g.audience_all_departments and cardinality(g.audience_department_ids) = 0) then
      raise exception 'Set the program''s Target Audience (levels and departments) first. The requirement applies to that audience.' using errcode = '23514';
    end if;
    new.scope_kind := case when g.audience_all_levels and g.audience_all_departments then 'all'
                           when g.audience_all_levels then 'departments'
                           when g.audience_all_departments then 'levels'
                           else 'departments_levels' end;
    new.department_ids := case when g.audience_all_departments then '{}' else g.audience_department_ids end;
    new.level_ids := case when g.audience_all_levels then '{}' else g.audience_level_ids end;
  end if;
  if new.required_type = 'none' then
    new.scope_kind := null; new.department_ids := '{}'; new.level_ids := '{}'; new.recurrence_months := null;
    new.deadline_kind := null; new.deadline_mmdd := null; new.deadline_days := null;
  end if;
  if new.scope_kind = 'all' then new.department_ids := '{}'; new.level_ids := '{}'; end if;
  if new.scope_kind = 'departments' then new.level_ids := '{}'; end if;
  if new.scope_kind = 'levels' then new.department_ids := '{}'; end if;
  if new.deadline_kind = 'fixed_date' then new.deadline_days := null; end if;
  if new.deadline_kind = 'days_after_hire' then new.deadline_mmdd := null; end if;
  if tg_op = 'INSERT' then
    new.created_by := coalesce(auth.uid(), new.created_by);
    new.rule_no := 1; new.rule_rev := 0;
    if public.lp_family_has_active(new.program_family_id) then      -- added to an active program (admins only, by RLS)
      new.status := 'approved'; new.approved_by := auth.uid(); new.approved_at := now(); new.self_approved := true;
    else
      new.status := 'draft'; new.approved_by := null; new.approved_at := null; new.self_approved := false;
    end if;
    return new;
  end if;
  -- UPDATE: the database owns numbering and approval fields.
  new.id := old.id; new.program_family_id := old.program_family_id;
  new.created_at := old.created_at; new.created_by := old.created_by;
  if approving then                                              -- set only by the activation trigger
    new.rule_no := old.rule_no; new.rule_rev := old.rule_rev; return new;
  end if;
  new.rule_no := old.rule_no; new.rule_rev := old.rule_rev; new.status := old.status;
  new.approved_by := old.approved_by; new.approved_at := old.approved_at; new.self_approved := old.self_approved;
  if old.status = 'approved' then
    major := new.required_type is distinct from old.required_type or new.scope_kind is distinct from old.scope_kind
          or new.department_ids is distinct from old.department_ids or new.level_ids is distinct from old.level_ids
          or new.scope_source is distinct from old.scope_source
          or new.recurrence_months is distinct from old.recurrence_months or new.deadline_kind is distinct from old.deadline_kind
          or new.deadline_mmdd is distinct from old.deadline_mmdd or new.deadline_days is distinct from old.deadline_days;
    minor := new.owner_id is distinct from old.owner_id or new.notes is distinct from old.notes
          or new.completion_definition is distinct from old.completion_definition;
    -- Approved rules: admins only (RLS covers direct edits; this covers the audience refresh from a program save).
    if (major or minor) and auth.uid() is not null and not public.is_admin() then
      raise exception 'This program has an approved compliance requirement. Changing its Target Audience changes who must complete it, so only an admin can make this change.' using errcode = '42501';
    end if;
    if major then new.rule_no := old.rule_no + 1; new.rule_rev := 0;
    elsif minor then new.rule_rev := old.rule_rev + 1; end if;
    if major or minor then
      new.approved_by := auth.uid(); new.approved_at := now(); new.self_approved := true;
    end if;
  end if;
  return new;
end;
$$;

create or replace function public.lp_audience_on_activation()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if not (old.status = 'draft' and new.status = 'active') then return new; end if;
  if new.supersedes_program_id is null
     and (new.created_at at time zone 'Asia/Manila')::date >= date '2026-11-18'
     and (new.audience_all_levels is null or new.audience_all_departments is null
          or (not new.audience_all_levels and cardinality(new.audience_level_ids) = 0)
          or (not new.audience_all_departments and cardinality(new.audience_department_ids) = 0)) then
    raise exception 'Set the Target Audience (levels and departments) before publishing this program.' using errcode = '23514';
  end if;
  return new;
end;
$$;

commit;
