-- The two L2 rating types become learning methods.
--
-- What:  Adds 'Confidence Self-Assessment' and 'Commitment / Action Plan' to learning_methods,
--        both L2, applicable in all three phases.
-- Why:   v5.35 makes the Method column read from the Learning Methods list on every row, replacing
--        the old LP_L2_TYPES dropdown. `_lpL2IsRating` tests assessments.type against exactly
--        these two names to decide whether Measure is a 1-5 rating or a pass mark. Without them in
--        the list, a designer could no longer mark an assessment as a rating, so unifying the
--        column would have quietly removed a capability.
-- Date:  2026-12-17. Approved by Sandra Barlao, 17 Dec 2026 ("we're going to go back to all of it
--        and fix it"). APPLIED 17 Dec 2026 and verified: both rows present, level l2, all phases.
-- Rollback: supabase/rollback/20261217110000_learning_methods_rating_types_ROLLBACK.sql
-- Release: Not preview-gated. Settings data, visible to both channels.

begin;
insert into public.learning_methods (name,is_active,suggested_level,applicable_phases)
select c.name,true,'l2',array['pre','during','post']
  from (values ('Confidence Self-Assessment'),('Commitment / Action Plan')) as c(name)
 where not exists (select 1 from public.learning_methods lm where lower(lm.name)=lower(c.name));
commit;
