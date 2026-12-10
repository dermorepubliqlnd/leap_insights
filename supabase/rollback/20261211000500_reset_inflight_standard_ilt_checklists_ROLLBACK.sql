-- Rollback for 20261211000500_reset_inflight_standard_ilt_checklists.sql
--
-- Restores the pre-2026-12-10 item list on scheduled ILT sessions using the Standard ILT Checklist
-- that still have no recorded progress. Both affected sessions (TS-2026-096, TS-2026-101) had zero
-- progress when the forward migration ran, so this returns them to exactly their prior state.
-- Run 20261210134500's rollback FIRST if the template itself is also being reverted.
-- The same no-progress guard applies, so this cannot discard a trainer's work either.

begin;
set local lock_timeout = '5s';

update public.session_checklists c
set items = '[
  {"task":"Create ILT Session in LMS","description":"Create the corresponding ILT session in the LMS using the confirmed schedule, facilitator, and applicable course settings.","phase":"pre","timelineDays":14,"mandatory":true,"custom":false,"notes":[]},
  {"task":"Confirm Facilitator(s) & Venue","description":"Confirm the lead/co-facilitators and secure the training room or virtual platform.","phase":"pre","timelineDays":14,"mandatory":true,"custom":false,"notes":[]},
  {"task":"Confirm Target Participants","description":"Confirm the intended participant population with the requesting department, program owner, or relevant managers.","phase":"pre","timelineDays":14,"mandatory":true,"custom":false,"notes":[]},
  {"task":"Send Training Announcement / Invitation","description":"Share the training schedule, objectives, venue/link, and applicable participant requirements.","phase":"pre","timelineDays":7,"mandatory":true,"custom":false,"notes":[]},
  {"task":"Review Session Plan & Materials","description":"Review the agenda, facilitator assignments, presentation deck, activities, job aids, assessments, and other session materials.","phase":"pre","timelineDays":7,"mandatory":true,"custom":false,"notes":[]},
  {"task":"Confirm Participant Roster","description":"Update the expected participant roster in LEAP based on confirmations, nominations, or registrations.","phase":"pre","timelineDays":1,"mandatory":true,"custom":false,"notes":[]},
  {"task":"Configure Assessments & Evaluation","description":"Ensure applicable pre/post assessments and the L1/course evaluation are prepared and accessible.","phase":"pre","timelineDays":1,"mandatory":true,"custom":false,"notes":[]},
  {"task":"Enroll Participants in LMS","description":"Enroll the confirmed participants in the corresponding LMS ILT session.","phase":"pre","timelineDays":2,"mandatory":true,"custom":false,"notes":[]},
  {"task":"Send Final Participant Reminder","description":"Send the final schedule, venue/link, and any preparation or pre-work instructions.","phase":"pre","timelineDays":1,"mandatory":true,"custom":false,"notes":[]},
  {"task":"Complete Session Readiness Check","description":"Confirm venue/platform, equipment, materials, presentation files, LMS setup, LEAP roster, assessments, evaluation links, and other session requirements.","phase":"pre","timelineDays":1,"mandatory":true,"custom":false,"notes":[]}
]'::jsonb
  || coalesce((
       select jsonb_agg(entry.i order by entry.n)
       from jsonb_array_elements(c.items) with ordinality entry(i, n)
       where entry.i->>'phase' = 'post'
     ), '[]'::jsonb)
from public.training_sessions s, public.checklist_templates t
where c.session_id = s.id
  and lower(btrim(t.title)) = 'standard ilt checklist'
  and c.template_id = t.id
  and s.status = 'scheduled'
  and s.delivery_type = 'ILT'
  and not exists (
    select 1 from jsonb_array_elements(c.items) item
    where item->>'completedOn' is not null
       or item->>'completedOnTs' is not null
       or coalesce((item->>'isNA')::boolean, false)
       or jsonb_array_length(coalesce(item->'notes','[]'::jsonb)) > 0
  );

commit;
