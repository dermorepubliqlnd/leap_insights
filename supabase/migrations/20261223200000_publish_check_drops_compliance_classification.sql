-- 20261223200000_publish_check_drops_compliance_classification
-- What:  Publishing no longer asks for a Compliance Classification. One check is removed from
--        lp_publish_issue(); every other publishing check stays word for word.
-- Why:   Sandra, 23 Dec 2026. The field was retired on 18 Dec (v5.41): the Category says whether a training is
--        tracked for compliance. The app stopped asking for it, but the database still refused every new training
--        saved without one ("Not ready to publish: Select a Compliance Classification in Training Details.").
-- Safe:  Stops without changing anything if the live function is not the version read on 23 Dec 2026.
-- Scope: SHARED DATABASE (Live and Preview). No table or record is changed.
-- Date:  2026-12-23. Approved by Sandra Barlao ("ok please fix"). Applied status: docs/STATUS.md.
-- Rollback: 20261223200000_publish_check_drops_compliance_classification_ROLLBACK.sql
begin;
set local lock_timeout = '5s';
do $fix$
declare f regprocedure := 'public.lp_publish_issue(public.learning_programs)'::regprocedure; d text; n text;
begin
  if (select md5(prosrc) from pg_proc where oid = f) <> '0031de599afbb603898453375102fe3a' then
    raise exception 'STOPPED, nothing changed: lp_publish_issue is not the version this file expects.'; end if;
  d := pg_get_functiondef(f);
  n := regexp_replace(d, '\n[^\n]*p\.compliance_classification is null then\s*return ''Select a Compliance Classification in Training Details\.'';\s*end if;', '');
  if length(d) - length(n) not between 100 and 260 or n ilike '%compliance_classification%'
     or n not like '%LMS Course Link is required%' or n not like '%Set the Target Audience%' then
    raise exception 'STOPPED, nothing changed: the check was not found in the expected form.'; end if;
  execute n;
end $fix$;
commit;
