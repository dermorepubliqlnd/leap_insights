-- Revision classification becomes a settings list.
--
-- What:  Creates public.change_rules -- one row per kind of change someone can make to a Learning
--        Program, carrying its classification: minor | major | locked. Seeds 38 rules across five
--        areas with the defaults Sandra set on 18 Dec 2026.
-- Why:   The rules deciding whether an edit is a minor revision or a new version were written into
--        _lpClassifyEdit in the frontend. Sandra's standing rule is that behaviour follows the
--        configurable settings lists, not hardcoded logic, so the classification now lives here and
--        an admin changes it in Settings -> Lists -> Revision Rules without a release.
-- Date:  2026-12-18. Approved by Sandra Barlao, 18 Dec 2026.
-- Rollback: 20261218140000_change_rules_ROLLBACK.sql
-- Release: Not preview-gated. change_rules is a shared settings list read by BOTH channels, like
--          learning_methods. Creating it changes nothing on its own: the frontend falls back to its
--          built-in classification for any key this table does not carry, so Live keeps today's
--          behaviour until the build that reads the table ships to Live.
--
-- Classification meanings, as Sandra defined them:
--   minor  -- the change helps deliver or describe the same training. Logs a revision (v1.1, v1.2)
--             against the version in place. No review.
--   major  -- the change alters what participants are expected to learn, do or demonstrate. Starts
--             a new draft version, which goes through review and approval before it publishes.
--   locked -- the field cannot be changed or modified at all once the version is published and in
--             use. The edit is refused rather than reclassified.
--
-- `detection` records how precisely the frontend can currently tell this change apart:
--   'row'    -- detected on its own
--   'group'  -- detected only together with the other rules sharing its `detect_group`; every rule
--               in that group behaves as the strictest classification set on any of them
--   'none'   -- no detector yet; the row is listed and editable, but nothing reads it
-- It is maintained by the application, never by an admin, and exists so the Settings page can say
-- plainly which rules are live instead of implying all 38 are.

begin;
set local lock_timeout = '5s';

create table if not exists public.change_rules (
  id             uuid primary key default gen_random_uuid(),
  key            text not null unique,
  area           text not null,
  name           text not null,
  classification text not null default 'minor',
  detection      text not null default 'none',
  detect_group   text,
  note           text,
  sort_order     integer not null default 0,
  is_active      boolean not null default true,
  created_at     timestamptz not null default now(),
  updated_at     timestamptz not null default now(),
  updated_by     uuid references public.profiles(id)
);

alter table public.change_rules
  drop constraint if exists change_rules_classification_chk;
alter table public.change_rules
  add constraint change_rules_classification_chk
  check (classification in ('minor','major','locked'));

alter table public.change_rules
  drop constraint if exists change_rules_detection_chk;
alter table public.change_rules
  add constraint change_rules_detection_chk
  check (detection in ('row','group','none'));

comment on table public.change_rules is
  'One row per kind of change to a Learning Program, and whether it is a minor revision, a new version, or not permitted at all. Read by the frontend classifier; seeded 18 Dec 2026.';

alter table public.change_rules enable row level security;

drop policy if exists change_rules_read on public.change_rules;
create policy change_rules_read on public.change_rules
  for select to authenticated using (true);

drop policy if exists change_rules_write on public.change_rules;
create policy change_rules_write on public.change_rules
  for all to authenticated
  using (exists (select 1 from public.profiles p where p.id = auth.uid() and p.is_admin))
  with check (exists (select 1 from public.profiles p where p.id = auth.uid() and p.is_admin));

grant select on public.change_rules to authenticated;
grant insert, update, delete on public.change_rules to authenticated;

-- Seed. Idempotent on key: re-running does not overwrite a classification an admin has changed.
insert into public.change_rules (key,area,name,classification,detection,detect_group,sort_order,note)
select v.key,v.area,v.name,v.cls,v.det,v.grp,v.ord,v.note from (values
  -- Training Details
  ('title_rename',       'Training Details','Rename training title',                 'minor','row',  null,            10,null),
  ('delivery_type',      'Training Details','Change delivery type',                  'locked','row', null,            20,'Locked by default: the delivery type decides the whole session workflow.'),
  ('category',           'Training Details','Change category',                       'minor','row',  null,            30,'Changing a category TO Enterprise or Regulatory Compliance belongs to the Compliance module, which is not built yet.'),
  ('description',        'Training Details','Update training description',           'minor','row',  null,            40,null),
  -- Target Audience
  ('audience_levels',    'Target Audience','Add or remove target job levels',         'major','group','audience',     10,null),
  ('audience_departments','Target Audience','Add or remove target departments',       'major','group','audience',     20,null),
  ('audience_scope',     'Target Audience','Change audience scope (All / Specific)',  'major','group','audience',     30,null),
  ('prereq_add',         'Target Audience','Add a prerequisite',                      'major','group','prereq',       40,null),
  ('prereq_remove',      'Target Audience','Remove a prerequisite',                   'major','group','prereq',       50,null),
  -- Contributors & Facilitators
  ('contrib_add',        'Contributors & Facilitators','Add a contributor',           'minor','row',  null,           10,null),
  ('contrib_remove',     'Contributors & Facilitators','Remove a contributor',        'minor','row',  null,           20,null),
  ('contrib_role',       'Contributors & Facilitators','Change contribution role',    'minor','row',  null,           30,null),
  ('contrib_owner',      'Contributors & Facilitators','Change training owner',       'minor','row',  null,           40,null),
  ('facilitator_add',    'Contributors & Facilitators','Add an accredited facilitator','minor','row', null,           50,null),
  ('facilitator_remove', 'Contributors & Facilitators','Remove an accredited facilitator','minor','row',null,         60,null),
  ('facilitator_accred', 'Contributors & Facilitators','Update accreditation details','minor','none', null,           70,'No accreditation fields exist on a contributor yet.'),
  -- Training Design
  ('objective_add',      'Training Design','Add a learning objective',                'major','group','objectives',   10,null),
  ('objective_modify',   'Training Design','Modify a learning objective',             'major','group','objectives',   20,null),
  ('objective_remove',   'Training Design','Remove a learning objective',             'major','group','objectives',   30,null),
  ('objective_reorder',  'Training Design','Reorder learning objectives',             'minor','none', null,           40,null),
  ('activity_add',       'Training Design','Add an activity',                         'major','row',  null,           50,null),
  ('activity_remove',    'Training Design','Remove an activity',                      'major','row',  null,           60,null),
  ('activity_rename',    'Training Design','Rename an activity',                      'minor','group','wording',      70,null),
  ('activity_reorder_in','Training Design','Reorder activities within a delivery part','minor','group','wording',     80,null),
  ('activity_reorder_x', 'Training Design','Reorder activities across phases',        'major','row',  null,           90,null),
  ('activity_method',    'Training Design','Change learning method',                  'minor','group','wording',    100,null),
  ('activity_level',     'Training Design','Change Kirkpatrick level',                'major','group','evaluations', 110,null),
  ('activity_objectives','Training Design','Change linked objectives',                'minor','none', null,          120,null),
  ('activity_completion','Training Design','Change completion requirement',           'major','row',  null,          130,null),
  ('activity_score',     'Training Design','Change required score or rating',         'major','group','evaluations', 140,null),
  ('activity_evaluator', 'Training Design','Change evaluator',                        'major','group','evaluations', 150,null),
  ('activity_timing',    'Training Design','Change activity timing',                  'major','group','evaluations', 160,null),
  ('activity_duration',  'Training Design','Change activity duration',                'minor','group','wording',    170,'Sessions already created keep the duration they were created with: it is copied onto the session at creation, not read live.'),
  -- Training Resources
  ('folder_link',        'Training Resources','Update Project Folder link',           'minor','row',  null,           10,null),
  ('lms_link',           'Training Resources','Update LMS Course Link',               'minor','row',  null,           20,null),
  ('resource_add',       'Training Resources','Add a learning resource',              'minor','group','resources',    30,null),
  ('resource_remove',    'Training Resources','Remove a learning resource',           'minor','group','resources',    40,null),
  ('resource_rename',    'Training Resources','Rename a learning resource',           'minor','group','resources',    50,null),
  ('resource_type',      'Training Resources','Change resource type',                 'minor','group','resources',    60,null),
  ('resource_audience',  'Training Resources','Change resource audience',             'minor','group','resources',    70,null)
) as v(key,area,name,cls,det,grp,ord,note)
where not exists (select 1 from public.change_rules r where r.key = v.key);

commit;

-- Verification (run after applying):
--   select area, count(*) , count(*) filter (where detection='none') as not_yet_detected
--     from public.change_rules group by area order by min(sort_order);
--   -- expect 38 rows across 5 areas.
