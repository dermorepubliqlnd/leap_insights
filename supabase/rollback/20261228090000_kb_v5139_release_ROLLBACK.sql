-- Undo 20261228090000_kb_v5139_release: puts back the wording of the three articles.
begin;
do $$ begin
  if (select count(*) from public.kb_entries where slug='training-calendar' and archived_at is null and strpos(content,$kb$## Follow-through on the calendar
Post-training activities show as cards on the day they're due, with the level, training, batch and facilitator.
- The color shows urgency: overdue, due today, due soon or upcoming.
- Click a card for details, then **Open Follow-Through** to go straight to the activity.
- Turn **Show Follow-Throughs** off to see training sessions only.

## Statuses
$kb$)>0) <> 1 or (select count(*) from public.kb_entries where slug='training-reports' and archived_at is null and strpos(content,$kb$The **Follow-Through** page groups activities by when they're due, such as Day 14, Day 30 or Day 60. The bar at the top shows how many learner results are recorded. Use **Action Required** to see only what's overdue, due today or due soon.

Open an activity to see its results and learners.
- Each learner shows as **Pending**, **Completed** or **Inactive**. A score or rating marks them Completed.
- **Due Soon** means within 14 days. Anything past its date shows **Overdue**.
- **L3** is rated from 1 to 5 for each learner and compared with the training's target. The due date is the deadline, so you can rate earlier.
- **L4** can be marked done only from its due date.

*What you do:* Mark people who have left as **Inactive**, under **More Options**, and give the reason, so they don't hold the batch open.
$kb$)>0) <> 1 or (select count(*) from public.kb_entries where slug='whats-new-december-2026' and archived_at is null and strpos(content,$kb$@@ Follow-Through || Grouped by when it's due, with a summary, filters and results for each activity. L3 can be rated before its due date. || Filter by **Action Required** and enter the result for each learner.
@@ Follow-through on the calendar || Cards show the activity, training, batch and facilitator on the day it's due. || Click a card, then **Open Follow-Through**.
$kb$)>0) <> 1 then
    raise exception 'STOPPED, nothing changed: an article has different wording than expected.'; end if;
end $$;

update public.kb_entries set content=replace(content,$kb$## Follow-through on the calendar
Post-training activities show as cards on the day they're due, with the level, training, batch and facilitator.
- The color shows urgency: overdue, due today, due soon or upcoming.
- Click a card for details, then **Open Follow-Through** to go straight to the activity.
- Turn **Show Follow-Throughs** off to see training sessions only.

## Statuses
$kb$,$kb$## Statuses
$kb$) where slug='training-calendar';

update public.kb_entries set content=replace(content,$kb$The **Follow-Through** page groups activities by when they're due, such as Day 14, Day 30 or Day 60. The bar at the top shows how many learner results are recorded. Use **Action Required** to see only what's overdue, due today or due soon.

Open an activity to see its results and learners.
- Each learner shows as **Pending**, **Completed** or **Inactive**. A score or rating marks them Completed.
- **Due Soon** means within 14 days. Anything past its date shows **Overdue**.
- **L3** is rated from 1 to 5 for each learner and compared with the training's target. The due date is the deadline, so you can rate earlier.
- **L4** can be marked done only from its due date.

*What you do:* Mark people who have left as **Inactive**, under **More Options**, and give the reason, so they don't hold the batch open.
$kb$,$kb$The **Follow-Through** page groups activities by when they're due, such as Day 14, Day 30 or Day 60. Open an activity to see its learners.
- Each learner shows as **Pending**, **Complete** or **Inactive**. A score or rating marks them Complete.
- **Due Soon** means within 14 days. Anything past its date shows **Overdue**.
- **L3** is rated from 1 to 5 for each learner and compared with the training's target.

*What you do:* Mark people who have left as **Inactive**, under **More Options**, so they don't hold the batch open.
$kb$) where slug='training-reports';

update public.kb_entries set content=replace(content,$kb$@@ Follow-Through || Grouped by when it's due, with a summary, filters and results for each activity. L3 can be rated before its due date. || Filter by **Action Required** and enter the result for each learner.
@@ Follow-through on the calendar || Cards show the activity, training, batch and facilitator on the day it's due. || Click a card, then **Open Follow-Through**.
$kb$,$kb$@@ Follow-Through || Grouped by when it's due, such as Day 14 or Day 30, with every learner listed. || Open what's due and enter the result for each learner.
$kb$) where slug='whats-new-december-2026';

commit;
