-- URGENT REPAIR. Regression introduced by 20261202070000_drop_facilitation_cost.sql.
--
-- That migration dropped profiles.can_manage_facilitation_rates and
-- profiles.can_view_training_costs, but left the trigger function
-- guard_profile_privileged_columns() still referencing both. The function is the BEFORE UPDATE
-- guard on public.profiles for non-administrators, so since 2026-12-02 EVERY non-admin update
-- to their own profile row fails with:
--
--   record "new" has no field "can_manage_facilitation_rates"
--
-- User-visible symptom: a non-admin who changes their own password succeeds in Supabase Auth,
-- but the follow-up write of must_change_password = false fails. They are therefore prompted
-- to change their password again at every sign-in, and see a red error toast.
--
-- This migration recreates the function with the two dropped columns removed. Nothing else is
-- changed: the same columns are protected, the same error message and errcode are raised, and
-- the trigger itself (trg_guard_profile_privileged_columns) is untouched.
begin;

create or replace function public.guard_profile_privileged_columns()
returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if auth.uid() is null or public.is_admin() then
    return new;
  end if;
  if new.is_admin is distinct from old.is_admin
  or new.is_reports_viewer is distinct from old.is_reports_viewer
  or new.dash_scope is distinct from old.dash_scope
  or new.form_trainer is distinct from old.form_trainer
  or new.form_idqa is distinct from old.form_idqa
  or new.form_cqa is distinct from old.form_cqa
  or new.position_id is distinct from old.position_id
  or new.supervisor_id is distinct from old.supervisor_id
  or new.is_active is distinct from old.is_active
  or new.email is distinct from old.email
  or new.employee_id is distinct from old.employee_id
  or new.workload_allocation_pct is distinct from old.workload_allocation_pct
  or new.role_effective_date is distinct from old.role_effective_date
  or new.id is distinct from old.id
  then
    raise exception 'Only an administrator can change access, role, or reporting-line fields on a profile.'
      using errcode = '42501';
  end if;
  return new;
end;
$$;

commit;
