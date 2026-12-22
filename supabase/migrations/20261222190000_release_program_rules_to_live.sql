-- 20261222190000_release_program_rules_to_live
-- Why: v5.80 releases the new Learning Library pages to Live ("please apply everything in live", Sandra Barlao, 22 Dec 2026).
--      Those pages have no Program Ownership field and no "Required?" question: the category decides compliance and an LMS
--      course link is asked instead. The database applied those rules only to Preview, so on Live every new program would
--      have been refused with "Program Ownership is required" and no field to fill in.
-- What: lp_preview_compliance_enabled() no longer asks whether the request comes from Preview. It still needs the
--      x-leap-compliance-workflow header, which only v5.80 and later send, so a page opened before the release keeps
--      the rules it was built for. Nothing else in the function changes. No data is changed.
-- Not released: Compliance cycles and QA Calibration keep their own Preview checks.
begin;
do $mig$
declare d text := pg_get_functiondef('public.lp_preview_compliance_enabled()'::regprocedure); n text;
begin
  n := regexp_replace(d, 'public\.is_preview_request\(\)\s+and\s+', '');
  if n = d or n ilike '%is_preview_request%' then raise exception 'lp_preview_compliance_enabled() is not in the expected form'; end if;
  execute n;
end $mig$;
commit;
