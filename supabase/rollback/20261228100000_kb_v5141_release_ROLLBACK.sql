-- Undo 20261228100000_kb_v5141_release: puts back the wording of the three articles.
begin;
do $$ begin
  if (select count(*) from public.kb_entries where slug='training-calendar' and archived_at is null and strpos(content,$kb$Click a card at the top, such as **Tentative** or **Confirmed**, to filter. Use **Type** to choose what shows: instructor-led, self-led, follow-through and more. You can save the view you want to open first.
$kb$)>0) <> 1
  or (select count(*) from public.kb_entries where slug='training-calendar' and archived_at is null and strpos(content,$kb$- To see only follow-throughs, or none, use the **Type** filter.
- For the full list across sessions, open **Follow-Through** in the menu.
$kb$)>0) <> 1
  or (select count(*) from public.kb_entries where slug='training-reports' and archived_at is null and strpos(content,$kb$## All follow-throughs in one place
Open **Follow-Through** in the menu, under Training Operations. It lists the post-training activities of every session, most urgent first.
- Click **Overdue**, **Due Today** or **Next 7 Days** to filter, or **My Assigned Activities** for yours.
- **Owner** is the facilitator in charge, or the L&D co-facilitator when an SME leads.
- **Evaluator** is the person or group assigned in the training. If none is assigned, the owner evaluates L2 tests and general activities.
- Click an activity to open it on its session page, where you enter the results.

*What you do:* Check your assigned activities each week.

## Follow-through for one session
A session's **Follow-Through** step groups activities by when they're due,$kb$)>0) <> 1
  or (select count(*) from public.kb_entries where slug='whats-new-december-2026' and archived_at is null and strpos(content,$kb$@@ Follow-Through page || One list of post-training activities across all sessions, with owner, evaluator, due date and progress. || Open **Follow-Through** in the menu and check **My Assigned Activities**.
@@ Follow-through on the calendar || Cards show the activity, training, batch and facilitator on the day it's due. **Type** replaces the Department filter. || Click a card, then **Open Follow-Through**.
$kb$)>0) <> 1 then
    raise exception 'STOPPED, nothing changed: an article has different wording than expected.'; end if;
end $$;

update public.kb_entries set content=replace(content,$kb$Click a card at the top, such as **Tentative** or **Confirmed**, to filter. Use **Type** to choose what shows: instructor-led, self-led, follow-through and more. You can save the view you want to open first.
$kb$,$kb$Click a card at the top, such as **Tentative** or **Confirmed**, to filter. You can save the view you want to open first.
$kb$) where slug='training-calendar';

update public.kb_entries set content=replace(content,$kb$- To see only follow-throughs, or none, use the **Type** filter.
- For the full list across sessions, open **Follow-Through** in the menu.
$kb$,$kb$- Turn **Show Follow-Throughs** off to see training sessions only.
$kb$) where slug='training-calendar';

update public.kb_entries set content=replace(content,$kb$## All follow-throughs in one place
Open **Follow-Through** in the menu, under Training Operations. It lists the post-training activities of every session, most urgent first.
- Click **Overdue**, **Due Today** or **Next 7 Days** to filter, or **My Assigned Activities** for yours.
- **Owner** is the facilitator in charge, or the L&D co-facilitator when an SME leads.
- **Evaluator** is the person or group assigned in the training. If none is assigned, the owner evaluates L2 tests and general activities.
- Click an activity to open it on its session page, where you enter the results.

*What you do:* Check your assigned activities each week.

## Follow-through for one session
A session's **Follow-Through** step groups activities by when they're due,$kb$,$kb$## Follow-through
The **Follow-Through** page groups activities by when they're due,$kb$) where slug='training-reports';

update public.kb_entries set content=replace(content,$kb$@@ Follow-Through page || One list of post-training activities across all sessions, with owner, evaluator, due date and progress. || Open **Follow-Through** in the menu and check **My Assigned Activities**.
@@ Follow-through on the calendar || Cards show the activity, training, batch and facilitator on the day it's due. **Type** replaces the Department filter. || Click a card, then **Open Follow-Through**.
$kb$,$kb$@@ Follow-through on the calendar || Cards show the activity, training, batch and facilitator on the day it's due. || Click a card, then **Open Follow-Through**.
$kb$) where slug='whats-new-december-2026';

commit;
