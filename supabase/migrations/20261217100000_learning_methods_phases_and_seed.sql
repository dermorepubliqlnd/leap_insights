-- Training-phase applicability on learning_methods, plus the owner's 26-method configuration.
--
-- What:  Adds applicable_phases text[] to public.learning_methods, renames six existing methods to
--        the owner's naming, inserts the seventeen she added, and sets the suggested level and the
--        applicable phases for all twenty-six.
-- Why:   Her proposal of 17 Dec 2026: each method is tagged to one or more training phases, so the
--        Pre-Training dropdown offers only methods meant for before the session, and so on.
--        Standardisation at the settings level, flexibility at the design level.
-- Date:  2026-12-17. Approved by Sandra Barlao, 17 Dec 2026. APPLIED 17 Dec 2026 via the Supabase
--        SQL editor: dry-run in a rolled-back transaction, applied, then verified — 26 rows, none
--        without phases, 10 carrying a level, none with a phase outside pre/during/post.
-- How:   applicable_phases is nullable and null means ALL phases, so a method an admin has not
--        tagged behaves exactly as before. The check constraint requires at least one element when
--        the array is present and allows only pre, during and post.
--        The six renames are safe: programs reference methods by id, not name. Usage was counted
--        first — Presentation 22 agenda rows, Demonstration 19, Simulation 19, Assessment 7,
--        Discussion 3, and Activity / Role Play / Self-Study / Video 0 each. Only the five with
--        data map one-to-one and unambiguously; the four that could have been read either way
--        carry no data, so no existing row is misdescribed by the rename.
--        Training Evaluation Survey is seeded Post-Training ONLY, though the owner's table also
--        ticked In-Training: L1 is the post-training reaction survey everywhere else in LEAP and
--        lpDesignRowLevelChange refuses it in any other phase, so an In-Training tick would have
--        set the method and then refused the level.
-- Rollback: supabase/rollback/20261217100000_learning_methods_phases_and_seed_ROLLBACK.sql
-- Release: Not preview-gated. learning_methods is a shared settings list read by both channels.
--          The column is additive and nullable; the renames and the new rows are visible to Live
--          immediately, which is intended — they are settings data, not behaviour.
--
-- The applied statement is reproduced below. It is idempotent: re-running it renames nothing twice,
-- inserts no duplicates (it checks by lower(name)) and simply re-asserts the configuration.

begin;
set local lock_timeout = '5s';

alter table public.learning_methods add column if not exists applicable_phases text[];
alter table public.learning_methods drop constraint if exists learning_methods_applicable_phases_chk;
alter table public.learning_methods add constraint learning_methods_applicable_phases_chk
  check (applicable_phases is null
         or (array_length(applicable_phases,1) >= 1
             and applicable_phases <@ array['pre','during','post']));

update public.learning_methods set name='Lecture / Presentation' where name='Presentation';
update public.learning_methods set name='Facilitated Discussion' where name='Discussion';
update public.learning_methods set name='Individual Activity'    where name='Activity';
update public.learning_methods set name='Role-Play'              where name='Role Play';
update public.learning_methods set name='Self-Paced eLearning'   where name='Self-Study';
update public.learning_methods set name='Video-Based Learning'   where name='Video';

insert into public.learning_methods (name,is_active,suggested_level,applicable_phases)
select c.name,true,c.lvl,c.phases from (values
  ('Lecture / Presentation',null::text,array['during']),
  ('Facilitated Discussion',null,array['during']),
  ('Demonstration',null,array['pre','during','post']),
  ('Guided Practice',null,array['during','post']),
  ('Individual Activity',null,array['pre','during','post']),
  ('Group Activity',null,array['pre','during','post']),
  ('Case Study',null,array['pre','during','post']),
  ('Role-Play',null,array['during','post']),
  ('Simulation',null,array['pre','during','post']),
  ('Workshop',null,array['during','post']),
  ('Self-Paced eLearning',null,array['pre','during','post']),
  ('Video-Based Learning',null,array['pre','during','post']),
  ('Reading / Independent Study',null,array['pre','during','post']),
  ('Coaching / Mentoring',null,array['pre','during','post']),
  ('On-the-Job Training',null,array['during','post']),
  ('Reflection Activity',null,array['pre','during','post']),
  ('Assessment','l2',array['pre','during','post']),
  ('Knowledge Check','l2',array['pre','during','post']),
  ('Practical Examination','l2',array['pre','during','post']),
  ('Return Demonstration','l2',array['pre','during','post']),
  ('Training Evaluation Survey','l1',array['post']),
  ('Workplace Observation','l3',array['pre','post']),
  ('Manager Evaluation','l3',array['pre','post']),
  ('Workplace Application Assessment','l3',array['pre','post']),
  ('Behavioral Follow-Up Survey','l3',array['post']),
  ('Business KPI Measurement','l4',array['pre','post'])
) as c(name,lvl,phases)
where not exists (select 1 from public.learning_methods lm where lower(lm.name)=lower(c.name));

update public.learning_methods lm set suggested_level=c.lvl, applicable_phases=c.phases
from (values
  ('Lecture / Presentation',null::text,array['during']),
  ('Facilitated Discussion',null,array['during']),
  ('Demonstration',null,array['pre','during','post']),
  ('Guided Practice',null,array['during','post']),
  ('Individual Activity',null,array['pre','during','post']),
  ('Group Activity',null,array['pre','during','post']),
  ('Case Study',null,array['pre','during','post']),
  ('Role-Play',null,array['during','post']),
  ('Simulation',null,array['pre','during','post']),
  ('Workshop',null,array['during','post']),
  ('Self-Paced eLearning',null,array['pre','during','post']),
  ('Video-Based Learning',null,array['pre','during','post']),
  ('Reading / Independent Study',null,array['pre','during','post']),
  ('Coaching / Mentoring',null,array['pre','during','post']),
  ('On-the-Job Training',null,array['during','post']),
  ('Reflection Activity',null,array['pre','during','post']),
  ('Assessment','l2',array['pre','during','post']),
  ('Knowledge Check','l2',array['pre','during','post']),
  ('Practical Examination','l2',array['pre','during','post']),
  ('Return Demonstration','l2',array['pre','during','post']),
  ('Training Evaluation Survey','l1',array['post']),
  ('Workplace Observation','l3',array['pre','post']),
  ('Manager Evaluation','l3',array['pre','post']),
  ('Workplace Application Assessment','l3',array['pre','post']),
  ('Behavioral Follow-Up Survey','l3',array['post']),
  ('Business KPI Measurement','l4',array['pre','post'])
) as c(name,lvl,phases) where lower(lm.name)=lower(c.name);

comment on column public.learning_methods.applicable_phases is
  'Training phases this method may be chosen in: pre, during, post. Null = all phases. A method already saved on a row still shows there even if its applicability later changes.';

commit;

-- Verification (run after applying):
--   select count(*) as total,
--          count(*) filter (where applicable_phases is null) as no_phases,
--          count(*) filter (where suggested_level is not null) as with_level
--     from public.learning_methods;
--   -- expected: 26 / 0 / 10
