-- Rollback for 20261223200000: puts the Compliance Classification check back, just before the final "return null".
-- New trainings saved without a classification cannot be published again after this.
begin;
set local lock_timeout = '5s';
do $undo$
declare f regprocedure := 'public.lp_publish_issue(public.learning_programs)'::regprocedure; d text := pg_get_functiondef(f); n text;
begin
  if d ilike '%compliance_classification%' then raise exception 'Nothing to roll back: the check is already there.'; end if;
  n := regexp_replace(d, '\n(\s*return null;\s*\n\s*end;)', E'\n  if public.lp_preview_compliance_enabled() and p.compliance_classification is null then\n    return ''Select a Compliance Classification in Training Details.'';\n  end if;\n\\1');
  if n = d then raise exception 'STOPPED, nothing changed: lp_publish_issue is not in the expected form.'; end if;
  execute n;
end $undo$;
commit;
