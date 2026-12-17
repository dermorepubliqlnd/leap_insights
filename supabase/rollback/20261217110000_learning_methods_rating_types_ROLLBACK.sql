-- Rollback for 20261217110000_learning_methods_rating_types.sql
--
-- Only safe while no training design references these two methods. Deactivating is the better
-- move if any does: a referenced method that is deleted leaves the row pointing at nothing.

begin;
delete from public.learning_methods
 where name in ('Confidence Self-Assessment','Commitment / Action Plan')
   and not exists (
     select 1 from public.learning_programs p
     cross join lateral jsonb_array_elements(coalesce(p.agenda::jsonb,'[]'::jsonb)) a
     cross join lateral jsonb_array_elements_text(coalesce(a->'methods','[]'::jsonb)) mid
     where mid = learning_methods.id::text);
commit;
