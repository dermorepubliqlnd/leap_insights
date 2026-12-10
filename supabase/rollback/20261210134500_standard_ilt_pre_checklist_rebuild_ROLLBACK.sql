-- Rollback for 20261210134500_standard_ilt_pre_checklist_rebuild.sql
-- Restores the 10 Pre-Training items of the Standard ILT Checklist exactly as they stood on
-- 2026-12-10 before the rebuild. Post-Training items are left as they are, since the forward
-- migration did not touch them.
-- Note: this does not undo any session checklist that was Synced or Reset to the new items in the
-- meantime -- those are per-session snapshots and are reset from the template individually.

begin;
set local lock_timeout = '5s';

update public.checklist_templates t
set items = '[
  {"task":"Create ILT Session in LMS","description":"Create the corresponding ILT session in the LMS using the confirmed schedule, facilitator, and applicable course settings.","timelineDays":14,"mandatory":true,"phase":"pre"},
  {"task":"Confirm Facilitator(s) & Venue","description":"Confirm the lead/co-facilitators and secure the training room or virtual platform.","timelineDays":14,"mandatory":true,"phase":"pre"},
  {"task":"Confirm Target Participants","description":"Confirm the intended participant population with the requesting department, program owner, or relevant managers.","timelineDays":14,"mandatory":true,"phase":"pre"},
  {"task":"Send Training Announcement / Invitation","description":"Share the training schedule, objectives, venue/link, and applicable participant requirements.","timelineDays":7,"mandatory":true,"phase":"pre"},
  {"task":"Review Session Plan & Materials","description":"Review the agenda, facilitator assignments, presentation deck, activities, job aids, assessments, and other session materials.","timelineDays":7,"mandatory":true,"phase":"pre"},
  {"task":"Confirm Participant Roster","description":"Update the expected participant roster in LEAP based on confirmations, nominations, or registrations.","timelineDays":1,"mandatory":true,"phase":"pre"},
  {"task":"Configure Assessments & Evaluation","description":"Ensure applicable pre/post assessments and the L1/course evaluation are prepared and accessible.","timelineDays":1,"mandatory":true,"phase":"pre"},
  {"task":"Enroll Participants in LMS","description":"Enroll the confirmed participants in the corresponding LMS ILT session.","timelineDays":2,"mandatory":true,"phase":"pre"},
  {"task":"Send Final Participant Reminder","description":"Send the final schedule, venue/link, and any preparation or pre-work instructions.","timelineDays":1,"mandatory":true,"phase":"pre"},
  {"task":"Complete Session Readiness Check","description":"Confirm venue/platform, equipment, materials, presentation files, LMS setup, LEAP roster, assessments, evaluation links, and other session requirements.","timelineDays":1,"mandatory":true,"phase":"pre"}
]'::jsonb
  || coalesce((
       select jsonb_agg(entry.i order by entry.n)
       from jsonb_array_elements(t.items) with ordinality entry(i, n)
       where coalesce(entry.i->>'phase','pre') = 'post'
     ), '[]'::jsonb),
  updated_at = now()
where lower(btrim(t.title)) = 'standard ilt checklist';

commit;
