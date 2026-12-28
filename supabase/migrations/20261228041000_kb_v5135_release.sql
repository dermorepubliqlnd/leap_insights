-- 20261228041000_kb_v5135_release
-- What:  Brings six Knowledge Base articles up to v5.135: creating a training, self-led set-up, the session page, the
--        training report and follow-through, Settings, and What changed in December 2026.
-- Why:   Sandra, 28 Dec 2026 ("push everything in live now"). The articles are updated with the release they describe.
-- Safe:  Knowledge Base text only. The previous wording of each article is kept in kb_entry_versions.
-- Date:  2026-12-28. Applied status: docs/STATUS.md. Rollback: 20261228041000_kb_v5135_release_ROLLBACK.sql
begin;
set local lock_timeout = '5s';
do $$ begin
  if (select count(*) from public.kb_entries where archived_at is null and slug in ('learning-programs','self-led-programs','training-calendar','training-reports','settings-targets','whats-new-december-2026')) <> 6 then
    raise exception 'STOPPED, nothing changed: an expected article is missing.'; end if;
end $$;

update public.kb_entries set title=$kb$Learning Library: create, publish and update a training$kb$, content=$kb$**Every training starts in the Learning Library. It holds the design, the team and the evaluations.**

## Create a training
Click **Create Training** and work through four steps. You can save an unfinished draft and come back to it.

| Step | What goes in |
|---|---|
| **Training Details** | Title, delivery type, category, description, target audience, project folder and LMS course link |
| **Contributors & Facilitators** | Who owns, designs and develops it, SMEs, and accredited facilitators (instructor-led only) |
| **Training Design** | Learning objectives, activities, assessments, evaluations and learning resources |
| **Review & Publish** | What's missing, objective coverage, then submit or publish |

*What you do:* Check the missing items on each step before you submit. The list shows exactly what's needed.

## Training Design
- Write your **TLOs** and **ELOs** first, or start with the activities and link them later.
- For each activity, choose the method, the objectives it serves and the minutes. The Kirkpatrick level comes from the method.
- An activity can have several methods, but only one Kirkpatrick level.
- An **L2** test asks for a **Passing Score**. Choose **Baseline** for a pre-test, or **No Passing Score**.
- **L3** needs an evaluator and a target rating from 1 to 5.

## Before you can publish
- **LMS Course Link** and project folder link
- At least one TLO and one ELO
- A name, method and minutes for every activity
- A timing for every post-training activity, follow-up test, L3 and L4

ELOs with no linked activity are only a reminder. They don't block publishing.

## If someone else saved first
LEAP warns you before you overwrite their work. Choose **Keep Editing**, **Save Mine Anyway** or open the latest version.

## Update a published training
Edit it and save. LEAP compares your changes and tells you what happens:

| Type of change | Examples | Result |
|---|---|---|
| Small | Wording, minutes, resources, contributors, facilitators, method | **Minor revision** (v1 to v1.1) |
| Affects what learners must do | Adding or removing activities or objectives, scoring, timing, audience, prerequisites | **New version**, reviewed and published again |

Reports stay grouped under the main version. Admins set these rules in **Settings → Lists → Revision Rules**.

## Contributor tags
Learner content ratings credit people tagged for design. Material ratings credit people tagged for development.
*What you do:* Keep tags and dates accurate; they feed ID and CD scorecards.

## Want the detail?
- [[Learning Methods Reference Guide]]
- [[Setting up a self-led training]]
- [[Scheduling and running a session (Training Calendar)]]
$kb$ where slug='learning-programs';

update public.kb_entries set title=$kb$Setting up a self-led training$kb$, content=$kb$**A self-led training is one list of course content, in the order learners take it, instead of an agenda for a session.**

## Set it up
1. In the **Learning Library**, click **Create Training** and set Delivery Type to **Self-led**.
2. Fill in Training Details, including the LMS course link, and Contributors.
3. In **Training Design**, add your objectives.
4. Under **Course Content**, add one row for each module, exercise or quiz, with its method, objectives and minutes.
5. Finish at **Review & Publish**.

*What you do:* Put the rows in the order learners should take them.

## The two sections
| Section | Use it for |
|---|---|
| **Course Content** | The course itself: modules, exercises, quizzes and feedback. For a pre-test, choose the assessment method and set Passing Score to **Baseline** |
| **After Completion** | Follow-through, such as on-the-job application, timed in days after the learner finishes |

## Good to know
- **Import CSV** loads many modules at once. The template has the module name and minutes.
- Accredited facilitators, the trainer checklist, breaks and session scheduling don't apply, so you won't see them.
- Self-led trainings can't be scheduled in the Training Calendar. Completion is tracked in the LMS.

## Want the detail?
- [[Learning Library: create, publish and update a training]]
- [[Learning Methods Reference Guide]]
$kb$ where slug='self-led-programs';

update public.kb_entries set title=$kb$Scheduling and running a session (Training Calendar)$kb$, content=$kb$**The Training Calendar is where every session is scheduled, delivered, closed and reported.**

## Find a session
Switch between **List**, **Month**, **Week** and **Day**. Click a card at the top, such as **Tentative** or **Confirmed**, to filter. You can save the view you want to open first.

## Statuses
{neutral:Tentative} → {accent:Confirmed} → {warning:In Progress} → {success:Delivery Complete}, or {danger:Cancelled}.

## Add a session
1. Click **+ Add Session** and pick a published training.
2. Leave the date blank to save it as **Tentative**, or enter a date and click **Continue**.
3. Add the facilitator, venue and other booking details, then confirm.

- Only facilitators accredited for the training are listed. Add others to the training first.
- The batch number is assigned with the first date.
- Confirming creates the trainer checklist automatically.

*What you do:* Use **Tentative** to pencil in a session you can't date yet.

## The session page
Steps run across the top: **Overview**, **Checklist**, **Delivery**, **Training Report** and **Follow-Through**. You can open them in any order. **Overview** shows **Next Steps**, including anything still open from earlier. Trainer Evaluation and Audit History are also there.

## On training day
In **Delivery**:
1. Add participants. Topics and scores stay grey until you do.
2. Mark attendance and topics covered.
3. Enter session-day scores as percentages. Points typed as 12/15 become 80%.
4. Add the recording link, or request an exemption.
5. Click **Mark Delivery Complete**.

**Bulk Upload** loads the roster or scores. Download the latest template; its Department column has a dropdown.

## After delivery is complete
The date, facilitator, venue and other session details are **locked**, even if delivery is reopened for attendance or scores. Only a supervisor above the facilitator, or an admin, can use **Correct Session Details**, and a reason is required. The recording link, notes, checklist, report and follow-through stay open.
*What you do:* Check the session details before you mark delivery complete.

## Cancelling
Choose a **cancellation reason**. Trainer unavailable, content not ready, logistics and other count as missed in Session Delivery Rate; rescheduled, business request and low enrollment don't.

## Want the detail?
- [[After the session: report, recording and follow-through]]
- [[Training Dashboard and Trainer Checklist]]
$kb$ where slug='training-calendar';

update public.kb_entries set title=$kb$After the session: report, recording and follow-through$kb$, content=$kb$**Send the training report within 2 working days of the last session day, then finish the follow-through.**

## Before the report
Delivery must be complete first: attendance, topics covered, session-day scores, and the recording link or an approved exemption.
*What you do:* Enter pre-tests as well as post-tests; Knowledge Gain needs both.

## The training report
1. Open **Training Report** on the session. It lists what's still missing.
2. Enter the learner survey results: responses, CSAT, NPS, content, material and facilitator ratings.
3. Click **Ready to Email**. For SME-led sessions, it's **Submit Survey Results**.
4. Click **View Report**, check it, then use **Download** to save it as a PDF or image.
5. Send it from Outlook, then click **Confirm Email Sent** and enter the date you sent it.

| Date sent | Report SLA |
|---|---|
| Within 2 working days of the last session day | {success:On time} |
| Later | {danger:Late} |

Weekends and holidays in Settings aren't counted. To change a report you've already sent, choose **Request Reopen** in the three-dot menu.

## No recording
Click **Request Recording Exemption** and give the reason. Once approved, the session shows **Exempted**. Typing "N/A" as the link isn't accepted.

## Follow-through
The **Follow-Through** page groups activities by when they're due, such as Day 14, Day 30 or Day 60. Open an activity to see its learners.
- Each learner shows as **Pending**, **Complete** or **Inactive**. A score or rating marks them Complete.
- **Due Soon** means within 14 days. Anything past its date shows **Overdue**.
- **L3** is rated from 1 to 5 for each learner and compared with the training's target.

*What you do:* Mark people who have left as **Inactive**, under **More Options**, so they don't hold the batch open.

## Want the detail?
- [[Scheduling and running a session (Training Calendar)]]
$kb$ where slug='training-reports';

update public.kb_entries set title=$kb$Settings: scorecard and department KPI targets$kb$, content=$kb$**Targets and lists live in Settings. Department targets have dates, so a change applies from its date without rewriting the past.**

## KPIs & Targets
- **Role KPIs**: the scorecard for each role, the same as in My Performance. View only.
- **Department KPIs**: tier, dimension, scored or supporting, target, weight, frequency.

*What you do:* To change a department target from today, click **New period**. It ends the current row yesterday and starts a new one. Use **Save** only to correct a row.

## Learning Library settings
- **Default L1 Targets**: content, material, facilitator and CSAT 3.5; NPS 85.
- **Default Passing Score**: new L2 assessments start at this score. Scores already set don't change.
- **SME & External Contacts**: the people offered as SMEs and facilitators.
- **Setup Mode**: lets editors change trainings already in use without a new version.

*What you do:* Turn Setup Mode off once your trainings are complete.

## Lists
| List | Good to know |
|---|---|
| **Learning Methods** | Set the phases for instructor-led and self-led. If nothing is selected, the method isn't offered there |
| **Revision Rules** | Decides which changes make a minor revision or a new version |
| **Departments** | Fills the dropdown in the participant template. Uploads no longer add departments |

Rename or deactivate an item that's already in use instead of deleting it.

## Want the detail?
- [[Learning Methods Reference Guide]]
- [[Department Performance: how the department is scored]]
$kb$ where slug='settings-targets';

update public.kb_entries set title=$kb$What changed in December 2026$kb$, content=$kb$**Training set-up, scheduling, session pages and reports are simpler, and self-led trainings have their own set-up.**

@@ Session page || Steps across the top, like Create Training. Overview shows Next Steps and what's coming up. || Open your session and follow **Next Steps**.
@@ Session details || Locked once delivery is complete. Supervisors and admins can correct them with a reason. || Check the date, facilitator and venue before you mark delivery complete.
@@ Scores || Entered as percentages. Points typed as 12/15 become 80%. || Enter 0 to 100.
@@ Training report || View and download it before you email it. The SLA uses the date you sent it. || Click **Confirm Email Sent** after sending.
@@ Follow-Through || Grouped by when it's due, such as Day 14 or Day 30, with every learner listed. || Open what's due and enter the result for each learner.
@@ Training Calendar || New homepage with List, Month, Week and Day views, and filters. || Click **+ Add Session** to schedule. Leave the date blank for Tentative.
@@ Bulk Upload || One button for roster and scores. The template has a department dropdown. || Download the latest template before your next session.
@@ Create Training || Learning Programs are now called trainings. Drafts can be saved unfinished, and LEAP warns you if someone else saved first. || Finish the missing items before you submit.
@@ Self-led trainings || One Course Content list with method and minutes for each row. || Set Delivery Type to **Self-led** when you create a training.
@@ Learning Methods || 14 methods in two groups, set separately for instructor-led and self-led. || Read the reference guide before you pick a method.
@@ Learning objectives || Publishing now needs at least one TLO and one ELO. || Add objectives when you next update a training.
@@ New look || White pages with stronger status colors and darker text. || Nothing to do.

## Want the detail?
- [[Scheduling and running a session (Training Calendar)]]
- [[After the session: report, recording and follow-through]]
- [[Setting up a self-led training]]
- [[Learning Methods Reference Guide]]
$kb$ where slug='whats-new-december-2026';

commit;
