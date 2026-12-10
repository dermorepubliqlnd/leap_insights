-- Rebuild the Pre-Training phase of the Standard ILT Checklist.
--
-- What:  Replaces the 10 Pre-Training items with 7 confirmation-style items, and shortens every
--        pre-training lead time to T-3 or T-1. Post-Training items are left exactly as they are.
-- Why:   Sessions are, in practice, confirmed at most 5 days before delivery, and the confirmed
--        trainee roster often lands 1-2 days before. Five of the ten pre items were due at T-14 or
--        T-7, so they were overdue the moment the session was confirmed, and no trainer action
--        could prevent it. The template also asked trainers to enroll participants (T-2) a day
--        BEFORE the roster was confirmed (T-1). Checklist items are now readiness CONFIRMATIONS of
--        work the published program already carries, not production tasks, so their lead times are
--        set by how long a fix would take, not by ideal preparation time.
-- Date:  2026-12-10. Approved by Sandra Barlao, 10 Dec 2026, in session.
-- Scope: Completed and cancelled sessions are untouched -- a session snapshots its checklist items
--        at creation and a template edit never flows back. In-flight sessions keep their current
--        items until someone uses Sync or Reset on the session's Overview tab.
-- Note:  The template TITLE must stay exactly 'Standard ILT Checklist'. The database function
--        trainer_checklist_private.trainer_checklist_item_kind() matches on that title to decide
--        which items LEAP verifies itself (the schedule row, Finalize Attendance, Finalize
--        Assessment Results, Complete & Submit Training Report). Renaming it, or creating a "v2"
--        template, silently turns all four back into manual, self-reported items.
-- Rollback: supabase/rollback/20261210134500_standard_ilt_pre_checklist_rebuild_ROLLBACK.sql
-- Release: Not preview-gated. checklist_templates is shared data and there is no preview-only
--        copy of a template, so this applies to both channels at once, by the owner's decision.

begin;
set local lock_timeout = '5s';

update public.checklist_templates t
set items = '[
  {"task":"Program Materials Accessible","description":"Open the published program materials -- deck, facilitator guide, handouts and job aids -- and confirm they are the current version. Raise an issue if anything is missing or cannot be opened.","timelineDays":3,"mandatory":true,"phase":"pre"},
  {"task":"ILT Session Created in LMS","description":"Create the ILT session inside the LMS course using the confirmed schedule, facilitator and location or link, and confirm the applicable assessments and evaluation are attached.","timelineDays":3,"mandatory":true,"phase":"pre"},
  {"task":"Facilitator(s), Venue & Logistics Confirmed","description":"Confirm the lead and co-facilitators, secure the training room or virtual platform, and arrange equipment, connectivity, meals and printing.","timelineDays":3,"mandatory":true,"phase":"pre"},
  {"task":"Participant Roster Confirmed","description":"Record the confirmed participant roster in LEAP, and enter the date the confirmed list was received in Roster received on the Checklist tab.","timelineDays":1,"mandatory":true,"phase":"pre"},
  {"task":"Participants Enrolled in LMS","description":"Enroll the confirmed participants in the LMS ILT session so they receive their notification and any pre-work.","timelineDays":1,"mandatory":true,"phase":"pre"},
  {"task":"Materials & Attendance Sheet Ready to Headcount","description":"Prepare handouts, materials and the attendance sheet to the confirmed headcount. Where printing is handled centrally, following up with admin remains the trainer''s responsibility.","timelineDays":1,"mandatory":true,"phase":"pre"},
  {"task":"Session Readiness Confirmed","description":"Final check the day before: venue or link tested, equipment working, materials on hand, LMS and assessments ready, and nothing changed since the session was confirmed.","timelineDays":1,"mandatory":true,"phase":"pre"}
]'::jsonb
  || coalesce((
       select jsonb_agg(entry.i order by entry.n)
       from jsonb_array_elements(t.items) with ordinality entry(i, n)
       where coalesce(entry.i->>'phase','pre') = 'post'
     ), '[]'::jsonb),
  updated_at = now()
where lower(btrim(t.title)) = 'standard ilt checklist';

commit;
