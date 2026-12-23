-- 20261223150000_kb_refresh_december
-- What:  Brings the in-app Knowledge Base up to date with v5.95: 10 articles corrected, 2 added (self-led set-up,
--        what changed in December). Then publishes every article: the in-app Knowledge
--        Base replaces LEAP_KB.html on Live. The Learning Methods
--        Reference Guide below was added on 23 Dec through the app, published; it is here as the record.
-- Why:   Sandra, 23 Dec 2026: check whether the Knowledge Base is still updated.
-- Safe:  Knowledge Base text only. The previous wording of every article is kept in kb_entry_versions.
-- Applied status: docs/STATUS.md. Rollback: 20261223150000_kb_refresh_december_ROLLBACK.sql
begin;
set local lock_timeout = '5s';

insert into public.kb_entries (category_id, slug, title, content, audience, keywords, sort_order, is_active)
select id, 'learning-methods', $kb$Learning Methods Reference Guide$kb$, $kb$This guide helps instructional designers select the appropriate learning method based on the **primary purpose of the activity**, rather than its format.

## 1. Learning & Application Methods
| Method | Description | Sample Activities |
|---|---|---|
| **Presentation / Demonstration** | Introduces concepts, information, processes or techniques through explanation or demonstration. | Lecture, product demonstration, instructional video, process walkthrough |
| **Facilitated Discussion** | Explores concepts and encourages participants to exchange ideas through guided interaction. | Group discussion, guided brainstorming, facilitated debrief |
| **Case Study** | Develops understanding, analysis and decision-making through realistic situations. | Customer complaint analysis, business scenario, incident review |
| **Practical Exercise** | Allows learners to practice knowledge or skills in a structured learning environment. | Role-play, simulation, hands-on exercise, guided practice |
| **Independent Study** | Allows learners to acquire knowledge independently using provided learning materials. | eLearning module, assigned reading, instructional video, research activity |
| **On-the-Job Application** | Reinforces learning by applying acquired knowledge and skills in the actual workplace. | Performing a work process, applying a coaching technique, completing a workplace assignment |
| **Coaching** | Provides individualized guidance, developmental feedback and support to improve performance. | One-on-one coaching, guided performance improvement, skills reinforcement |
| **Reflection / Action Planning** | Encourages learners to reflect on their learning and identify actions for future application. | Learning journal, personal action plan, reflection questions |

## 2. Assessment & Evaluation Methods
| Method | Description | Sample Activities | Suggested Kirkpatrick Level |
|---|---|---|---|
| **Survey** | Collects information, perceptions or baseline data for a specific purpose. | Training needs survey, confidence survey, self-assessment questionnaire | Depends on purpose |
| **Training Feedback** | Measures learners' reactions to the learning experience, including relevance and perceived value. | Training evaluation form, course satisfaction survey | L1 – Reaction |
| **Knowledge Assessment** | Measures the learner's acquisition, understanding or retention of knowledge. | Pre-test, post-test, quiz, knowledge check | L2 – Learning |
| **Skills Assessment** | Measures the learner's ability to demonstrate a specific skill against defined criteria. | Graded role-play, practical examination, coaching certification | L2 – Learning |
| **Workplace Behavior Evaluation** | Measures whether learners apply acquired knowledge and skills in their actual work environment. | Manager observation, behavioral checklist, post-training performance evaluation | L3 – Behavior |
| **Business Results Measurement** | Measures business or organizational outcomes associated with a learning intervention. | Productivity, quality scores, error reduction, customer satisfaction | L4 – Results |

## 3. Understanding the differences
Some activities may appear similar but serve different purposes.
| Activity | Purpose | Method |
|---|---|---|
| Role-play | Practice a skill | **Practical Exercise** |
| Role-play | Demonstrate proficiency against a rubric | **Skills Assessment** |
| Workplace assignment | Apply newly acquired skills | **On-the-Job Application** |
| Workplace observation | Evaluate sustained application | **Workplace Behavior Evaluation** |
| Instructional video | Shown and explained by a facilitator | **Presentation / Demonstration** |
| Instructional video | Watched independently | **Independent Study** |
| Questionnaire | Establish baseline confidence | **Survey** |
| Questionnaire | Measure satisfaction with training | **Training Feedback** |
| Questionnaire | Measure knowledge acquisition | **Knowledge Assessment** |

**Guiding principle:** The activity name describes what the learner does; the method identifies why the activity is included in the learning design.

The suggested Kirkpatrick levels are defaults, not fixed classifications. The actual level should reflect what the activity is intended to measure.

## Using this in LEAP
- Choose the method in **Training Design**. The list shows only the methods available for that delivery type and phase.
- LEAP fills in the level from the method. If the level doesn't match what you want to measure, choose the method that does.

*What you do:* Ask "Why is this activity here?" before you pick the method.
$kb$, 'everyone', $kb$learning method, methods, kirkpatrick, level, L1, L2, L3, L4, role-play, survey, quiz, case study, coaching, assessment, evaluation, instructional design$kb$, 2, true from public.kb_categories where slug='learning-programs'
on conflict (slug) do nothing;

update public.kb_entries set title=$kb$How to sign in and reset your password$kb$, content=$kb$**Sign in with your work email and password.**

## Sign in
1. Open LEAP Insights from the link shared by L&D.
2. Enter your work email and password.
3. First time? Use the temporary password from L&D. You'll be asked to set your own password before you continue.

*What you do:* Choose a password of at least 8 characters that you don't use elsewhere.

## Forgot your password
Enter your email on the sign-in page, click **Forgot password?**, then follow the email link to set a new one.
*What you do:* If the email doesn't arrive in a few minutes, check junk mail, then raise a RICA ticket.

## Change your password
Click **Password** at the bottom of the sidebar, enter your current password and the new one twice, then save.

## Want the detail?
- [[Getting help: raise a RICA ticket]]
$kb$ where slug='sign-in';

update public.kb_entries set title=$kb$Finding your way around LEAP$kb$, content=$kb$**The sidebar groups LEAP by what you're doing; you only see the pages your access allows.**

| Group | Pages | Who sees them |
|---|---|---|
| Performance | **My Performance**, **Team Performance**, **Department Performance** | Everyone · people leaders · Department Head and authorized management |
| Learning Management | **Learning Library** | Everyone |
| Training Operations | **Training Dashboard**, **Training Calendar**, **Trainer Checklist** | Everyone |
| Quality Assurance | **Instructional Design**, **Content Development**, **Trainer Evaluation**, **QA Reports** | By form access |
| Administration | **User Management**, **Reports**, **Settings** | Admins |
| Resources | **Knowledge Base** | Everyone |

*What you do:* Press **Ctrl K** (or click the search bar at the top) to jump to any session, program or person.

## Help on every page
Click the **?** at the top right to open help for the page you're on.

## Want the detail?
- [[Users, roles and access]]
$kb$ where slug='navigating';

update public.kb_entries set title=$kb$Your Personal Development Plan (PDP)$kb$, content=$kb$**Have at least one PDP verified each quarter; it counts 5% of your scorecard.**

## The flow
{neutral:Draft} → {warning:Pending Approval} → {neutral:Not Started} → {accent:Ongoing} → {accent:Submitted} → {success:Verified}

1. On **My Performance**, under **Development Plan**, create your PDP with a target date. You can break it into milestones.
2. Click **Submit for approval**. Your supervisor approves it or sends it back with a note.
3. Once approved, start it. With milestones, set the first one to **In Progress**.
4. When done, submit it with proof (certificate, output or LMS record).
5. Your supervisor verifies it. If something's missing, it comes back as {warning:Returned} with a note.

*What you do:* Get your plan approved early, then submit with proof before the quarter ends. With no verified PDP at quarter end, the PDP KPI rates 1.

## Changing or stopping a plan
| Before you start | After you start |
|---|---|
| Edit it. Changes to an approved plan go back for approval | Use **Request date change**; your supervisor approves the new date |
| Delete it | Cancel it with a reason |

## Good to know
- Your direct supervisor approves and verifies; an admin is the backup. You can't verify your own.
- Until the quarter ends, a missing PDP shows **In progress**, not a low score.

## Want the detail?
- [[Verifying PDPs and entering quarter-end ratings]]
$kb$ where slug='pdp';

update public.kb_entries set title=$kb$Verifying PDPs and entering quarter-end ratings$kb$, content=$kb$**You approve and verify PDPs for your direct reports, and at quarter end you enter EEI and LEI for supervisors.**

## Approve a new plan
Plans waiting for you show as {warning:Pending Approval}. Click **Review**, then approve it, edit it, or send it back with a note.

*What you do:* Approve quickly. Your team member can't start until you do.

## Verify a finished PDP
1. Open the {accent:Submitted} item from **Team Performance**.
2. Check the proof.
3. Verify it, or return it with what's missing.

*What you do:* Verify within the quarter. A PDP counts only once verified.

## Date changes
After a plan has started, a new target date needs your approval. The request appears on the PDP.

## Quarter-end ratings (EEI, LEI, KR)
1. Open the supervisor's scorecard from **Team Performance** and switch to **Quarter**.
2. In **Quarter-end ratings**, enter EEI and LEI (1–5, from the HR survey) and click **Save ratings**.
3. The Director enters their own KR Achievement % on **My Performance** (Quarter view).

## Want the detail?
- [[Your Personal Development Plan (PDP)]]
$kb$ where slug='verify-pdp';

update public.kb_entries set title=$kb$Learning Library: create, publish and update a program$kb$, content=$kb$**Every training starts as a Learning Program. It holds the design, the team and the evaluations.**

## Create a program
Click **+ Add Learning Program** and work through four steps. You can save a draft and come back.

| Step | What goes in |
|---|---|
| **Training Details** | Title, delivery type, category, description, target audience, project folder and LMS course link |
| **Contributors & Facilitators** | Who owns, designs and develops it, SMEs, and accredited facilitators (instructor-led only) |
| **Training Design** | Learning objectives, activities, assessments, evaluations and learning resources |
| **Review & Publish** | What's missing, objective coverage, then submit or publish |

*What you do:* Follow the yellow **Missing on this step** note. It lists exactly what's needed.

## Training Design
- Write your **TLOs** and **ELOs** first, or start with the activities and add them later.
- For each activity, choose the method, the objectives it serves, the requirement and the minutes. The Kirkpatrick level comes from the method.
- An L2 before training is a baseline, so it needs no passing score.

## Before you can publish
- At least one TLO and one ELO
- At least one activity with an estimated time
- For self-led: a name for every module and a method for every activity

ELOs with no linked activity are only a reminder. They don't block publishing.

## Update a published program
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
- [[Setting up a self-led program]]
- [[Scheduling and running a session (Training Calendar)]]
$kb$, keywords=$kb$learning program, learning library, training design, TLO, ELO, objectives, publish, version, revision, module$kb$ where slug='learning-programs';

insert into public.kb_entries (category_id, slug, title, content, audience, keywords, sort_order, is_active)
select id, 'self-led-programs', $kb$Setting up a self-led program$kb$, $kb$**A self-led program is built as modules that hold activities, instead of an agenda for a session.**

## Set it up
1. In the **Learning Library**, click **+ Add Learning Program** and set Delivery Type to **Self-led**.
2. Fill in Training Details and Contributors.
3. In **Training Design**, add your objectives.
4. Name Module 1 and add its activities. Click **+ Add another module** for the next one.
5. Finish at **Review & Publish**.

*What you do:* Put modules in the order learners should take them.

## The three sections
| Section | Use it for |
|---|---|
| **Before the Course** | Optional. A baseline test or a reading. Turn it on when you need it |
| **Learning Modules** | The course itself: lessons, exercises, quizzes and feedback |
| **After Completion** | Follow-through, such as on-the-job application, timed in days after the learner finishes |

## Good to know
- **Import CSV** loads many modules at once. The template has module, module name, activity and minutes.
- Accredited facilitators, the trainer checklist, breaks and session scheduling don't apply, so you won't see them.
- Self-led programs can't be scheduled in the Training Calendar.

## Want the detail?
- [[Learning Library: create, publish and update a program]]
- [[Learning Methods Reference Guide]]
$kb$, 'everyone', $kb$self-led, SLT, eLearning, module, self-paced, online course, LMS$kb$, 3, false from public.kb_categories where slug='learning-programs'
on conflict (slug) do nothing;

update public.kb_entries set title=$kb$Scheduling and running a session (Training Calendar)$kb$, content=$kb$**The Training Calendar is where every session is scheduled, delivered, closed and reported.**

## Find a session
Switch between **List**, **Month**, **Week** and **Day**. Click a card at the top, such as **Tentative** or **Confirmed**, to filter. You can save the view you want to open first.

## Statuses
{neutral:Tentative} → {accent:Confirmed} → {warning:In Progress} → {success:Delivery Complete}, or {danger:Cancelled}.

## Add a session
1. Click **+ Add Session** and pick a published program.
2. Leave the date blank to save it as **Tentative**, or enter a date and click **Continue**.
3. Add the facilitator, venue and other booking details, then confirm.

- Only facilitators accredited for the program are listed. Add others to the program first.
- The batch number is assigned with the first date.
- Confirming creates the trainer checklist automatically.

*What you do:* Use **Tentative** to pencil in a session you can't date yet.

## On training day
Open the session and follow **Next Steps**. In **Delivery**:
1. Add participants. Topics and scores stay grey until you do.
2. Mark attendance and topics covered.
3. Enter session-day scores.
4. Add the recording link, or request an exemption.
5. Click **Mark Delivery Complete**.

**Bulk Upload** loads the roster or scores. Download the latest template; its Department column has a dropdown.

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

| Submitted | Report SLA |
|---|---|
| Within 2 working days of the last session day | {success:On time} |
| Later | {danger:Late} |

To change a submitted report, click **Request Reopen**.

## No recording
Click **Request Recording Exemption** and give the reason. Once approved, the session shows **Exempted**. Typing "N/A" as the link isn't accepted.

## Follow-through
The **Follow-Through** page lists what happens after training: post-training activities, follow-up tests, L3 and L4.
- Each learner shows as **Pending**, **Complete** or **Inactive**. A score or rating marks them Complete.
- L3 is rated for each learner, or for a sample if the program says so.

*What you do:* Mark people who have left as **Inactive** so they don't hold the batch open.

## Want the detail?
- [[Scheduling and running a session (Training Calendar)]]
$kb$, keywords=$kb$training report, SLA, recording, exemption, reopen, follow-up, retention, L3, attendance, scores, knowledge gain$kb$ where slug='training-reports';

update public.kb_entries set title=$kb$Training Dashboard and Trainer Checklist$kb$, content=$kb$**The Training Dashboard shows delivery at a glance; the Trainer Checklist tracks pre- and post-training tasks.**

## Training Dashboard
Scheduled vs delivered hours, sessions by type and category, learner feedback, trainer workload against capacity (each trainer's allocation % from User Management) and items needing action.
*What you do:* Check the items needing action weekly: reports due, sessions still in progress, L3 follow-ups due.

## Trainer Checklist
Instructor-led sessions get the checklist automatically once confirmed. Each task has a **recommended date**.
- Tasks are open or done. They aren't marked late and don't affect your scorecard.
- Open preparation tasks show in **Next Steps** on training day, but they don't stop you from completing delivery.
- Only a supervisor or admin can reopen a done task.

*What you do:* Tick tasks as you go.

## Want the detail?
- [[Scheduling and running a session (Training Calendar)]]
$kb$ where slug='training-dashboard';

update public.kb_entries set title=$kb$Users, roles and access$kb$, content=$kb$**Admins add users, set their supervisor and choose what each person can see and do.**

## Access options
| Setting | Gives |
|---|---|
| Admin | Everything, including User Management, Reports and Settings |
| Reports Viewer | QA Reports for everyone; Department Performance |
| Dashboard Access: Full View | Department Performance and organization-wide figures |
| Form access (Trainer Eval / ID QA / CD QA) | Can create those forms |

People leaders see **Team Performance** automatically when someone reports to them.

## Add or change a user
New users get a temporary password and must change it at first sign-in. Set **Supervisor** and, for a transfer that started earlier, its **Effective from** date. **Delivery Allocation %** drives trainer capacity.
*What you do:* Deactivate leavers instead of deleting them. A deactivated user can no longer sign in.

## Want the detail?
- [[Settings: scorecard and department KPI targets]]
$kb$ where slug='user-management';

update public.kb_entries set title=$kb$Settings: scorecard and department KPI targets$kb$, content=$kb$**Targets and lists live in Settings. Targets have dates, so a change applies from its date without rewriting the past.**

## Dashboard KPI Targets
- **Role KPIs**: target, data source, weight and dates per role.
- **Department KPIs**: tier, dimension, scored or supporting, target, weight, frequency.

*What you do:* To change a target from today, click **New period**. It ends the current row yesterday and starts a new one. Use **Save** only to correct a row.

## Learning Library settings
**Default L1 Targets** (content, material, facilitator and CSAT 3.5; NPS 85), **SME & External Contacts**, and **Setup Mode**, which lets editors change programs already in use without a new version.
*What you do:* Turn Setup Mode off once your programs are complete.

## Lists
| List | Good to know |
|---|---|
| **Learning Methods** | Set Before, During and After for instructor-led and self-led. If nothing is selected, the method isn't offered there |
| **Revision Rules** | Decides which changes make a minor revision or a new version |
| **Departments** | Fills the dropdown in the participant template. Uploads no longer add departments |

Rename or deactivate an item that's already in use instead of deleting it.

## Want the detail?
- [[Learning Methods Reference Guide]]
- [[Department Performance: how the department is scored]]
$kb$ where slug='settings-targets';

insert into public.kb_entries (category_id, slug, title, content, audience, keywords, sort_order, is_active)
select id, 'whats-new-december-2026', $kb$What changed in December 2026$kb$, $kb$**Training set-up, scheduling and session pages are simpler, and self-led programs now have their own set-up.**

@@ Training Calendar || New homepage with List, Month, Week and Day views, and filters. || Click **+ Add Session** to schedule. Leave the date blank for Tentative.
@@ Session page || Next Steps shows what to do now. Delivery and Follow-Through each have one page. || Open your session and follow **Next Steps**.
@@ Bulk Upload || One button for roster and scores. The template has a department dropdown. || Download the latest template before your next session.
@@ Self-led programs || Built as modules with activities and estimated time. || Set Delivery Type to **Self-led** when you add a program.
@@ Learning Methods || 14 methods in two groups, set separately for instructor-led and self-led. || Read the reference guide before you pick a method.
@@ Learning objectives || Publishing now needs at least one TLO and one ELO. || Add objectives when you next update a program.

## Want the detail?
- [[Scheduling and running a session (Training Calendar)]]
- [[Setting up a self-led program]]
- [[Learning Methods Reference Guide]]
$kb$, 'everyone', $kb$new, update, release, december$kb$, 0, false from public.kb_categories where slug='whats-new'
on conflict (slug) do nothing;

update public.kb_entries set content=replace(content,'[[Attendance, assessments and the training report]]','[[After the session: report, recording and follow-through]]') where content like '%[[Attendance, assessments and the training report]]%';
update public.kb_entries set content=replace(content,'Every main page has a **?** next to its title that opens the right article.','The **?** at the top right opens the article for the page you''re on.') where slug='welcome';
-- the guide was already added through the app; this adds the two instructional video rows
update public.kb_entries set content=$kb$This guide helps instructional designers select the appropriate learning method based on the **primary purpose of the activity**, rather than its format.

## 1. Learning & Application Methods
| Method | Description | Sample Activities |
|---|---|---|
| **Presentation / Demonstration** | Introduces concepts, information, processes or techniques through explanation or demonstration. | Lecture, product demonstration, instructional video, process walkthrough |
| **Facilitated Discussion** | Explores concepts and encourages participants to exchange ideas through guided interaction. | Group discussion, guided brainstorming, facilitated debrief |
| **Case Study** | Develops understanding, analysis and decision-making through realistic situations. | Customer complaint analysis, business scenario, incident review |
| **Practical Exercise** | Allows learners to practice knowledge or skills in a structured learning environment. | Role-play, simulation, hands-on exercise, guided practice |
| **Independent Study** | Allows learners to acquire knowledge independently using provided learning materials. | eLearning module, assigned reading, instructional video, research activity |
| **On-the-Job Application** | Reinforces learning by applying acquired knowledge and skills in the actual workplace. | Performing a work process, applying a coaching technique, completing a workplace assignment |
| **Coaching** | Provides individualized guidance, developmental feedback and support to improve performance. | One-on-one coaching, guided performance improvement, skills reinforcement |
| **Reflection / Action Planning** | Encourages learners to reflect on their learning and identify actions for future application. | Learning journal, personal action plan, reflection questions |

## 2. Assessment & Evaluation Methods
| Method | Description | Sample Activities | Suggested Kirkpatrick Level |
|---|---|---|---|
| **Survey** | Collects information, perceptions or baseline data for a specific purpose. | Training needs survey, confidence survey, self-assessment questionnaire | Depends on purpose |
| **Training Feedback** | Measures learners' reactions to the learning experience, including relevance and perceived value. | Training evaluation form, course satisfaction survey | L1 – Reaction |
| **Knowledge Assessment** | Measures the learner's acquisition, understanding or retention of knowledge. | Pre-test, post-test, quiz, knowledge check | L2 – Learning |
| **Skills Assessment** | Measures the learner's ability to demonstrate a specific skill against defined criteria. | Graded role-play, practical examination, coaching certification | L2 – Learning |
| **Workplace Behavior Evaluation** | Measures whether learners apply acquired knowledge and skills in their actual work environment. | Manager observation, behavioral checklist, post-training performance evaluation | L3 – Behavior |
| **Business Results Measurement** | Measures business or organizational outcomes associated with a learning intervention. | Productivity, quality scores, error reduction, customer satisfaction | L4 – Results |

## 3. Understanding the differences
Some activities may appear similar but serve different purposes.
| Activity | Purpose | Method |
|---|---|---|
| Role-play | Practice a skill | **Practical Exercise** |
| Role-play | Demonstrate proficiency against a rubric | **Skills Assessment** |
| Workplace assignment | Apply newly acquired skills | **On-the-Job Application** |
| Workplace observation | Evaluate sustained application | **Workplace Behavior Evaluation** |
| Instructional video | Shown and explained by a facilitator | **Presentation / Demonstration** |
| Instructional video | Watched independently | **Independent Study** |
| Questionnaire | Establish baseline confidence | **Survey** |
| Questionnaire | Measure satisfaction with training | **Training Feedback** |
| Questionnaire | Measure knowledge acquisition | **Knowledge Assessment** |

**Guiding principle:** The activity name describes what the learner does; the method identifies why the activity is included in the learning design.

The suggested Kirkpatrick levels are defaults, not fixed classifications. The actual level should reflect what the activity is intended to measure.

## Using this in LEAP
- Choose the method in **Training Design**. The list shows only the methods available for that delivery type and phase.
- LEAP fills in the level from the method. If the level doesn't match what you want to measure, choose the method that does.

*What you do:* Ask "Why is this activity here?" before you pick the method.
$kb$ where slug='learning-methods';
update public.kb_entries set is_active=true where archived_at is null and not is_active;
do $$
begin
  if exists (select 1 from public.kb_entries where archived_at is null and not is_active) or (select content not like '%top right%' from public.kb_entries where slug='welcome') then
    raise exception 'STOPPED, nothing changed: an article did not update.';
  end if;
  if (select count(*) from public.kb_entries where slug in ('sign-in','navigating','pdp','verify-pdp','learning-programs','self-led-programs','training-calendar','training-reports','training-dashboard','user-management','settings-targets','whats-new-december-2026')) <> 12 then
    raise exception 'STOPPED, nothing changed: an expected article is missing.';
  end if;
end $$;
commit;
