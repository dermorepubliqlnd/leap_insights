-- Undo 20261222190000: the program rules apply to Preview requests only again.
-- Roll back index.html first (see docs/STATUS.md, release v5.80); otherwise Live cannot publish new programs.
begin;
do $mig$
declare d text := pg_get_functiondef('public.lp_preview_compliance_enabled()'::regprocedure); n text;
begin
  if d ilike '%is_preview_request%' then raise exception 'Already limited to Preview'; end if;
  n := regexp_replace(d, '(\$function\$\s*select\s+)', '\1public.is_preview_request() and ', 'i');
  if n = d then raise exception 'lp_preview_compliance_enabled() is not in the expected form'; end if;
  execute n;
end $mig$;
commit;
