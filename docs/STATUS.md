# Development Status — LEAP Insights

**Last updated: 2026-12-18.** Handing over to another agent? Read [Handover](HANDOVER.md) first. Update this file whenever something moves between sections.

Four categories, and the distinction matters:

- **Implemented and live** — built, released, in daily use
- **Built, awaiting release** — working in Preview, not yet on Live
- **Approved, not built** — the owner has decided; implementation is pending
- **Proposed / undecided** — under discussion, not approved, do not build

---

## 1. Implemented and live

Core platform, in daily use:

- Learning Programs with family-based versioning, review and publication
- Training Calendar and Training Sessions (ILT, VILT, Self-led, External, Ad-hoc)
- Session checklists with timestamped completion and history
- Training Reports with SLA tracking, reopen requests and recording exemptions
- SME Observations
- Trainer Evaluation, Instructional Design QA, Content Development QA, with frozen criteria versions
- QA Calibration
- Performance: My Performance, Team Performance, L&D Performance
- Supervisor KPIs with monthly snapshots and targets
- PDP and Scorecard, with hierarchy-scoped access enforced in the database
- User Management, Settings, Audit Log
- Knowledge Base
- Preview channel with database-level gating

Recent:

- **2026-12-02 — Facilitation cost removed entirely.** All cost features, fields, screens and database columns removed from application and database. Historical rate and cost data archived to the owner's project folder before removal. Released to Live.
- **2026-12-03 — Profile guard repaired.** A trigger function still referenced two columns dropped by the cost removal, which had been failing every non-admin profile write since 2026-12-02 (symptom: non-admins re-prompted to change their password at every sign-in). Repaired and verified. Migration `20261203020000_repair_profile_guard_after_cost_drop.sql`.

---

## 1b. Release to Live — v5.24 (11 Dec 2026)

`preview/index.html` copied to root `index.html` unchanged, at the owner's explicit instruction. Pre-release Live file: **`a36dc29`** — roll back with `git checkout a36dc29 -- index.html`.

Shipped together, because a release is a whole-file copy:

| | |
| --- | --- |
| v5.24 | Trainer Checklist pre-training rebuild — automatic schedule row, Roster received date, Late roster timing |
| v5.23 | Objective linking on evaluation rows and the Review & Publish coverage card |
| v5.22 | Learning Objectives on Training Design |

The owner was told before the copy that v5.23's objective-linking path had never been exercised (noted 5 Dec) and accepted it reaching Live untested: it is advisory and cannot block publishing, and the release went out on a Friday evening.

**Verification is incomplete.** All four inline script blocks pass `node --check`, and the released file is byte-identical to the Preview file whose behaviour was verified against the same shared database earlier the same day. Live loaded far enough to hydrate its data store on the first check. But the Live tab then signed out, and Chrome stopped responding to navigation, so **the checklist board was never confirmed rendering on Live by eye**. The owner was asked to hard-refresh and confirm. If anything is wrong, roll back to `a36dc29` — the checklist template change is data, not code, and is unaffected either way.

---

## 1c. Live feedback after v5.24 — logged, NOT fixed

Raised by the owner while reviewing Live on 11 Dec 2026. **Do not fix these without being asked** — the owner is still gathering feedback and will say when to start. Keep adding to this list.

| # | Where | What | Raised |
| --- | --- | --- | --- |
| 1 | Create Training → step 1 → **Target Audience** card | Level and department selectors appeared missing on Live. **Cause identified 11 Dec: see row 2 — the guided wizard is channel-gated, so Live renders the non-wizard form instead.** Not a cache problem and not a release regression | 11 Dec 2026 |
| 2 | **The whole guided Create Training wizard is Preview-only, by code** | `_lpRevOn()` returns `window.LEAP_CHANNEL==='preview'`, and `_lpWizOn()` is built on it, so the five-step wizard (Training Details → Contributors & Facilitators → Training Design → Learning Requirements → Review & Publish) never renders on Live. Live falls back to the older single-page program form. This is the same gate that controls the **review and publish workflow** — `_lpInReview`, the review banner, approver routing. The matching database rules were released and enforced on Live on 5 Dec, so **only the front-end gate is left**. Turning it on for Live is a one-line change to `_lpRevOn()`, but it switches on the review workflow at the same time, so it needs deciding and testing together, not flipping quietly | 11 Dec 2026 |

---

## 1d. Release to Live — v5.25, Learning Library channel gates (11 Dec 2026)

`_lpRevOn()` and `_lpReqOn()` now return `true` on both channels. Approved by the owner, who is the only person working in the Learning Library at present and is testing over the weekend. Pre-release Live file: **`567ab7a`** — roll back with `git checkout 567ab7a -- index.html`.

Released together because they are coupled: `LP_WIZ` always renders a Learning Requirements step, so `_lpRevOn()` on its own would give Live a wizard with an empty step 4. `_lpReqOn()` also gates `_lpAudOn()`, and with it the Target Audience job-level and department selectors — the thing reported missing from Live earlier the same day (feedback item 1, which was never a cache problem).

**Live gains:** the five-step Create Training wizard; the review and publish workflow (Submit for review, the For Review tab, In Review / Returned badges, the approver checkbox in User Management); the Learning Requirements step; the audience selectors.

**Intended consequences:**

- Drafts created on or after `LP_REQ_REQUIRED_FROM` (18 Nov 2026) must answer *"Required?"* before they can be published. Both current test drafts fall under this.
- Compliance *rules* become settable on Live while the Compliance *module* stays preview-only behind `_cmpOn()` and `Perms.canView` — data capture without the reporting view.

**Unchanged:** Compliance module, QA Calibration, Knowledge Base.

**Not verified on Live by the agent** — the Live session could not be used without signing in, which was not done. The owner is testing directly. Worth checking first: the wizard appears on a draft program; step 1 shows Job Levels and Departments; step 4 renders; Submit for review behaves; and publishing a pre-18-Nov program is not newly blocked.

---

## 1e. Weekend revision log — Preview only, NOT released to Live

The owner is testing on Live and feeding back; fixes go to **Preview first** and are released to Live in batches, not one at a time. Keep appending here. Live is on **v5.25** (`index.html` at `10391d6`); anything below marked *Preview* is not on Live yet.

| Rev | What | Reported | State |
| --- | --- | --- | --- |
| v5.25a | **Stale create-draft validation.** `lpCreateDraft()` wrote `_lpCreateErrs` once and nothing recomputed it, so "Enter a training title.", "Select a delivery type." and "Select a category." stayed on screen after the fields were filled. Each field now clears its own message on input/change via `_lpCreateErrClear()`. The node is removed in place, not by re-rendering, because re-rendering per keystroke steals focus from the input. The delivery-type select already re-rendered on change, so it clears first or the stale message returns | 11 Dec, Live | **Preview** |
| v5.25a | **Default Training Checklist removed from Create Training.** `const checklist=ilt` → `ilt&&!isNew`. Still shown when editing an existing program, which is where it is needed: publishing an instructor-led program requires a checklist, and that check is unchanged | 11 Dec, Live | **Preview** |

| v5.25b | **Add Contributor modal rebuilt** to the UI standards: header with icon, title, description and close; a two-option path selector (Select from Contact List / Add New Contact) so creating a contact is visible instead of hidden at the bottom of a dropdown; searchable people picker (`_lpsddHtml`, standard B1) grouped L&D / Contact Directory with "+ Add new contact" pinned under a divider; contributions as selectable cards; training owner as one toggle with a short explanation; right-aligned footer with consistent button sizes; 560px, widening to 880px for a new contact. **No behaviour change** — the picker is a thin layer over the existing `<select>`, which stays in the DOM as the source of truth, and the toggle drives the original radio pair, kept visually hidden | 11 Dec, design review | **Preview** |
| v5.25b | **Picker panel clipping.** The panel is absolutely positioned and was cut off twice: first by `.lp-mo-bd`'s scrolling, then by Chrome's user-agent `overflow:auto` on `<dialog>`. Both now overflow while a picker is open | 11 Dec, found in testing | **Preview** |

| v5.25c | **Add Facilitator rebuilt** to match Add Contributor: header with icon and close, two-option path selector, searchable people picker grouped L&D / Contact Directory, right-aligned footer | 12 Dec, design review | **Preview** |
| v5.25c | **Accreditation now applies to both paths.** An existing person was silently recorded as `accreditationStatus='accredited'` with no expiry and no notes, while a new contact was asked for all three — the same facilitator carried different data depending on where they were picked from. Status and date are required either way; expiry and notes optional either way | 12 Dec, owner's decision | **Preview** |
| v5.25c | **One modal width in both routes.** The modal no longer widens for a new contact, so it does not resize as the person switches path. Supersedes the earlier 560 / 880 split in the design spec | 12 Dec, owner | **Preview** |
| v5.25c | **Bug fixed, introduced by v5.25b.** `lpAddTrainingPerson` looked for its Cancel button at `.lp-wz-foot`, which the Contributor rebuild renamed to `.lp-mo-ft`, so adding a **new SME** would have thrown on a null reference. Now accepts either and tolerates neither. Not reported — found while rebuilding the facilitator modal | 12 Dec | **Preview** |

| v5.25d | ~~Person details auto-populate on the existing-person path in Add Contributor and Add Facilitator.~~ **Built, then reverted the same day (v5.25e).** On a roster person the card restated the name already shown in the picker and a department that is always Learning & Development, so it read as filler. Reverted in full — CSS, the three helpers, both markup hosts and both handler hooks — leaving the modal as it was at v5.25c. **Do not rebuild it in this shape.** If it is revisited, the useful version is directory contacts only, without the Name row | 14 Dec, owner | **Reverted** |
| v5.25d | **Organization renamed Department** throughout the Learning Library people UI and the Contact Directory settings — the modal contact field, the facilitator table header, the person-details dialog, the settings table and its search placeholder. Label only; the stored column stays `organization`. Decided because SMEs are internal | 14 Dec, owner | **Preview** |
| v5.25d | **Directory SMEs now show their department** in the contributors table instead of an em dash, matching what the facilitator table already did | 14 Dec | **Preview** |
| v5.25d | **Implementation Settings removed from Create Training.** The Default Training Checklist picker and its help entry are gone from the wizard. An instructor-led program now takes the checklist automatically via `_lpDefaultChecklistId()`, which resolves it **only when exactly one active template exists** — today, Standard ILT Checklist, NEO having been retired on 11 Dec. With two or more active templates there is a real choice, so the publish check still asks and points to Program Information, where the picker remains. **If a second checklist template is ever activated, this silently stops auto-filling** — that is deliberate, but it is the thing to remember | 14 Dec, owner | **Preview** |

**Awaiting approval — not applied, and NOT in this repository yet:** the SQL sits in the owner's project folder under `Claude outputs/` as `20261214120000_lnd_contacts_first_last_name.sql` with its paired `_ROLLBACK.sql`, and moves into `supabase/migrations/` and `supabase/rollback/` when she approves it. It splits `lnd_contacts.full_name` into `first_name` / `last_name` so the contact form can capture them separately, as `profiles` already does. `full_name` is kept as a stored column maintained by a BEFORE trigger rather than converted to a generated column, because converting would drop `lnd_contacts_identity_uniq` with it and make an imperfect backfill destructive. The backfill extends the surname backwards over Filipino and Spanish particles (dela, de, san, santa…) so *dela Cruz* and *San Jose* split correctly. **Review the split before applying.** The matching form change (First name / Last name inputs) is held until the columns exist.

**Decided 12 Dec 2026, no longer open:** contribution options stay at three (Design, Develop, SME) — Reviewer and Other are not added, so QA rating credit is unchanged. External contacts stay SME-only; contributions remain roster-only and no schema change is made.

**Still open on this design, needs the owner's decision** — the spec asks for things LEAP does not have:

- **Auto-populated contact details on the existing-contact path** (full name, contact type, organization, position, email). Directory contacts hold all of these; roster profiles do not have Organization.

| v5.25e | **Reverted the v5.25d person-details card** (see the struck row above). The Department rename, the Implementation Settings removal and the directory-SME department fix all stay | 14 Dec, owner | **Preview** |

| v5.26 | **Agenda rows now carry a stable `id`, and In-Training evaluation settings are keyed to it.** They were keyed only by a content signature (part + topic text + duration + sorted method ids), so renaming a topic, changing its duration, adding a method or moving it to another part orphaned that row's evaluation, criteria and level details on the next load. `design` on the in-memory row hid it within a session; `_lpAgendaRow` does not persist `design`, so the loss only appeared after a reload. All four cases verified failing before and passing after, against the real key function. The signature lookup is **kept as a fallback** so data saved before this change still resolves — do not remove it until every program has been re-saved. **No migration**: ids are assigned lazily and persisted on the next save of each program. One consequence worth expecting: the first save of a legacy program legitimately reports "agenda changed", because the stored agenda really does gain ids. `_lpAgendaRow` deliberately does **not** invent an id — `lpSaveScoped` compares the new agenda against `before.agenda` normalised through that same function, and a fresh id per call would report a change on every save | 14 Dec, found in assessment | **Preview** |

**Assessment, 14 Dec:** the owner's Training Design enhancement brief was assessed against this build — see [Training Design Assessment](TRAINING_DESIGN_ASSESSMENT_2026-12-14.md). The v5.26 fix above is item 0 of that assessment and was applied on the owner's instruction to proceed with the best judgement call. Six decisions remain open for her; nothing else from the brief is built.

| v5.27 | **Multiple Terminal Learning Objectives**, each with its own Enabling Learning Objectives, numbered TLO n and ELO n.m, with inline editing, add, remove and reorder on both levels. `_lpTlos` reads the old single-TLO shape without touching stored data, so viewing a legacy program changes nothing; `_lpEnsureObjectives` converts it in place and only the edit handlers call that. **ELO ids are carried across the conversion**, so every `objectiveId` already set on an evaluation row still resolves, and reordering never breaks a link — numbering is derived from position, the id is permanent. Verified: legacy read, conversion, a second TLO, and a reorder that swaps TLO order with both links still resolving. **No migration** | 14 Dec, owner | **Preview** |
| v5.27 | **Design Summary allocation bar.** Stacked bar plus legend showing pre / in-training (excl. breaks) / post as minutes and percentages of total learning time, with breaks stated beside it as excluded. Reproduces the owner's worked example exactly: 25m 10.2%, 165m 67.3%, 55m 22.4%, 3h00 scheduled, 4h05 learning. The fourth tile is renamed Net Learning Time → **Total Learning Time**. **Breaks are deliberately not a fourth slice** — they are scheduled room time, not learning, and giving them a percentage of a base they are excluded from would make the labels disagree with the widths; the brief's own mockup legend is internally inconsistent on this point, the §3 text is not, and the text is what was built. **Display only — it writes nothing.** `durationHours` / `durationMinutes` stay derived from the agenda alone, because a session's `durationHours` means hours per training day and feeds Training Hours reporting; folding pre and post time into it would overstate hours in every report that reads it | 14 Dec, owner | **Preview** |

| v5.27a | **Design Summary rebuilt to the mockup**: one horizontal band — title, two tiles (Scheduled Session, Total Learning Time) with info tooltips, then the allocation bar and its legend beside them. Pre-Training and Post-Training lose their own tiles; those minutes now read off the legend. **The percentage base changed with the layout.** The brief's §3 text excludes breaks from the base; the mockup shows Break as a fourth legend row with its own percentage, which only adds up if the base includes it. The owner chose the mockup, so the base is total participant time (pre + in-training including breaks + post), all four segments total 100%, and the bar widths now agree with the printed percentages. Break is grey, apart from the three learning phases. Still display only — it writes nothing | 14 Dec, owner | **Preview** |

| v5.27b | **Design Summary moved above Learning Objectives**, and section colours aligned with the allocation bar — Pre-Training amber, In-Training blue, Post-Training purple — so a colour means the same thing in the summary and in the section it points at. These are **section** colours and stay deliberately unrelated to the Kirkpatrick level chips, which keep their own palette. Terminology standardised to **In-Training** (was "During Session") in the phase labels and the agenda card title | 14 Dec, owner's UI review | **Preview** |

| v5.27c | **Pre- and Post-Training durations were under-counted.** A phase table is assembled from two places — planning activities in the phase plan, and evaluation rows that live in `assessments` (L2) and `evaluation_config` (L3/L4) and are pulled in by their `phase` key — but `_lpPhaseMinutes` only ever summed the first kind. So a Pre-Training row carrying a Kirkpatrick level, such as a baseline assessment, displayed its duration in the table and contributed **zero** to Total Learning Time and to the allocation bar. Post-Training had the identical hole. Now summed from `_lpDesignRows`, so every row in the table counts once. Verified: a pre phase of a 10-minute pre-reading plus a 15-minute baseline assessment reported 10 before and reports 25 after. The Enable Pre-Training switch is a separate mechanism and still zeroes the phase when off | 14 Dec, reported on Preview | **Preview** |

| v5.28 | **Compact hierarchical Learning Objectives editor** — point 2 of the owner's UI review, her biggest concern. The v5.27 version nested a bordered block, a two-row textarea and a repeated "Enabling Learning Objectives" heading per TLO, so two TLOs with two ELOs each filled a screen. Now one row per objective: number chip, single-line field, row actions; ELOs sit in an indented group under their TLO with a left rule instead of another box. Card header carries a "2 TLOs · 4 ELOs" count and a collapse toggle (reuses `lpDesignToggle` with the key `obj`). **Not taken from the mockup:** the per-card View/Edit pills — edit state belongs to the wizard step, and a second edit control inside one card would be a new interaction with its own state; the brief's §13 says not to add elements just because the mockup shows them. **Kept though the mockup drops them:** move up/down, because §4 asks for reordering and numbering is derived from position, so they are the only way to change an objective's number; sized to match delete so the row stays compact | 15 Dec, owner's UI review | **Preview** |

| v5.29 | **Point 7 — no Part container for single-part training.** The grouping was already suppressed for self-led single-module programs; it now applies whenever there is one part, so "Part 1" appears only once a second part exists and the label is doing real work. The Delivery Parts tile is hidden at one part too, and the empty-table message reads "No topics yet" rather than "No topics in this part yet". "Add another part" sits outside the containers and is unaffected, so a one-part program can still become two | 15 Dec, owner's UI review | **Preview** |
| v5.29 | **Point 10 — sticky step footer.** Back, Discard, Save as Draft and Save & Next stay reachable on a long Training Design page instead of needing a scroll to the bottom. Scoped by its own class, because `.lp-wz-foot` is also used inside dialogs where sticky would be wrong. The button set already mirrored between View and Edit (Back + Edit + Next against Back + Discard + Save as Draft + Save & Next), so position and alignment hold across the two modes without further change | 15 Dec, owner's UI review | **Preview** |

| v5.30 | **Point 4 — the three activity tables now share one vocabulary and one order.** The name column is **Activity** everywhere (In-Training said "Agenda") and the timing column is **Timing** everywhere (Pre said "Days Before", Post said "Due"). Order is the owner's revision: Activity → Method → Level → Objectives → Evaluator → Measure → Timing → Required → Duration, Duration last. **Method now precedes Level**, reversing the v5.21 order, on her reasoning that what an activity *is* should be chosen before what it measures. Objectives moves out from under the activity name into its own column. A phase omits what it cannot use and the shared columns keep their relative position: Evaluator is Post-Training only, Timing has no meaning inside the session. Objectives is **kept** in In-Training — the "Evaluations during the session" sub-table renders through the same row builder with phase `during` and those rows do carry an `objectiveId`; dropping the column would have taken the selector away from them. Ordinary agenda topics show a dash there, since they have no objective link yet. Row actions unified on the overflow menu (the agenda row was a bare ✕) and the add action reads **+ Add activity** in all three (was "+ Add Row" and "+ Add Topic"). Verified: all three phases follow the sequence with shared columns in the same relative position, and the hand-built agenda row aligns with the shared header in both view and edit. **Required needed no change** — both tables already render Yes / — identically; the difference in the review was data, not markup | 15 Dec, owner's UI review | **Preview** |

| v5.31 | **Required column removed** from all three activity tables, on the owner's call that everything planned into a design is required in practice, so the flag only ever said yes and cost a column. The stored `required` value is left untouched on existing rows and still carries when a row changes level, so a real optional/mandatory distinction can be reintroduced later without data loss — it is simply no longer asked for or shown | 15 Dec, owner | **Preview** |

**Point 5 (Method-first input) — read, not built.** Level is not a field on the row; it IS the row's storage location. `_lpDesignRowLevel` returns the row's source, and changing Level physically moves the record between stores: plain activity ↔ `assessments` (L2) ↔ `evaluation_config.l3` ↔ `.l4`. Method is then scoped BY level through `LP_DESIGN_EVAL_METHODS` (L1 fixed to the post-training survey, L2 → `LP_L2_TYPES`, L3 → `LP_L3_METHODS`, L4 → none), and Measure is fully derived from level (L2 → passing %, or Rating 1–5, or "Pre only"; L4 → target + unit; everything else → "Complete"). So the current Level → Method → Measure order is a real data dependency, not a UI preference, which is why the hint reads "Set the Level on the row to make it an evaluation."

Making Method drive Level needs one unified method list where each entry carries a suggested level — which is **exactly the open Activity Type decision** (assessment §7, decision 2: extend `learning_methods` with a suggested level and a counts-as-learning-time flag, or keep two separate lists). Point 5 is blocked on that decision, not on effort. Once it is made, "Knowledge Test → suggests L2" and "Break → Level and Measure not applicable" fall out of the list rather than being hardcoded, which is what the brief's §7 asked for.

| v5.32 | **Option A — one list.** The owner chose a single Learning Methods list over a separate Activity Type list (17 Dec). A method now carries a **suggested Kirkpatrick level** and **counts as learning time**, set in Settings › Lists › Learning Methods (dialog fields plus two columns in the table, following the existing per-list-extra-fields pattern of Deliverable Types and Venues). Choosing a method on an activity row fills a **blank** level from the method and never overwrites one already set, with a toast saying where it came from; Pre/Post rows go through `lpDesignRowLevelChange` so the record moves stores properly, In-Training rows set `design.evaluation` directly. **This delivers UI review point 5 and brief §7.** Breaks are now list-driven: a method explicitly flagged as not learning time is a break, whatever it is called. **The `lm_break`/`lm_lunch` preset match is kept as a fallback**, so a method already in the list that has not been flagged yet — including those two — behaves exactly as before; without that fallback, an existing "Break" entry would have silently started counting as learning time. Verified before and after the migration, and with unflagged list entries | 17 Dec, owner | **Preview, behind the migration** |

**Applied 17 Dec 2026:** `supabase/migrations/20261217090000_learning_methods_level_and_time.sql` added `suggested_level` (text, checked against l1–l4) and `counts_as_learning_time` (boolean) to `learning_methods`. Both nullable, no default, no backfill, so every existing method keeps its present behaviour: no suggested level, counts as learning time. The app reads `counts_as_learning_time !== false`, so null and true are the same. Dry-run in a rolled-back transaction, applied, then both columns and the check constraint read back from `information_schema` and `pg_constraint`. Rollback: `supabase/rollback/20261217090000_learning_methods_level_and_time_ROLLBACK.sql`, safe at any point — the app falls back to its previous behaviour and the break presets were never removed.

**Sequencing note for the Live release:** v5.32's Settings dialog writes both columns on save, so the app code must never reach a database without this migration. It is applied on the shared database, so Live is already safe whenever v5.32 is released there.

| v5.33 | **Training-phase applicability on each method**, the owner's proposal of 17 Dec. A method is tagged to one or more phases in Settings › Lists › Learning Methods (three checkboxes, at least one required), and each phase's dropdown offers only the methods tagged for it. The settings table gains a Phases column. **The preservation rule is the important half:** a method already saved on a row keeps showing there after an admin narrows its phases — the same treatment a deactivated method already gets — so narrowing applicability never silently strips a method from designs that were valid when written. Null or empty phases means all phases, so an untagged method behaves as before. Verified: filtering per phase, untagged methods, empty arrays, rows that already hold an out-of-phase method, and a null method | 17 Dec, owner | **Preview** |
| v5.33 | **The method list is now the owner's 26.** Six renamed (Presentation → Lecture / Presentation, Discussion → Facilitated Discussion, Activity → Individual Activity, Role Play → Role-Play, Self-Study → Self-Paced eLearning, Video → Video-Based Learning), seventeen added, and all twenty-six given their suggested level and phases. **Usage was counted before renaming:** Presentation 22 agenda rows, Demonstration 19, Simulation 19, Assessment 7, Discussion 3 — those five map one-to-one and unambiguously. Activity, Role Play, Self-Study and Video, the four whose mapping could have been read either way, had **zero** rows each, so no existing design is misdescribed. **Dropped from the owner's table:** the Classification field (she confirmed the mockup was ideation only) and Training Evaluation Survey's In-Training tick — L1 is the post-training reaction survey everywhere in LEAP and `lpDesignRowLevelChange` refuses it elsewhere, so that tick would have set the method and then refused the level | 17 Dec, owner | **Applied + Preview** |

| v5.34 | **Level reads as L1–L4 on the design page**; Settings keeps the full definition (L2 · Learning), where an admin is deciding what a level means. `_lpDesignLevelBadge` takes a `full` flag and the row's level select now uses the short labels | 17 Dec, owner | **Preview** |
| v5.34 | **Method dropdown sorted alphabetically.** With 26 methods the Settings list order is no longer something anyone can hold in their head | 17 Dec, owner | **Preview** |

| v5.35 | **The Method column now reads from the Learning Methods list on every row** — the bug the owner reported. It used to render that list only for a plain activity; the moment a row gained a level it became an assessment and the column switched to `LP_L2_TYPES`, so picking "Assessment" from the 26 turned into "Skills Demonstration" from the list she had just replaced. One list was the point of the 17 Dec decision, so the old evaluation vocabulary is gone from that column. `type` is still written on an assessment — `lpDesignRowMethods` sets it from the chosen method's name — because `_lpL2IsRating` reads it to tell a 1–5 rating from a scored test. **The two rating types were added to the list as methods** (migration `20261217110000`, applied and verified) so that capability survives; without them, unifying the column would have quietly removed the ability to mark an assessment as a rating. An assessment saved earlier whose `type` is not a method name keeps it and shows it as a greyed "was: …" note until someone picks a method | 17 Dec, owner | **Preview** |
| v5.35 | **One method per row.** The checkbox menu is a plain dropdown. Rows saved with more than one method — **20 of them, up to 3 on a row** — still show the extras greyed beside the dropdown as "also: …", and collapse to the single pick when someone changes the row. The owner's instruction was to keep one, replace where sensible, leave blank where undecidable; showing the extras until the row is touched means nobody loses information without seeing it first, and no bulk data edit was made | 17 Dec, owner | **Preview** |

| v5.36 | **The Level is no longer editable on a row — it follows the method's suggested level from Settings.** One place decides what a method measures, and picking "Knowledge Check" gets L2 without a second question. This **reverses the v5.32 rule**: the method is now the authority, so changing it changes the level, the row moves stores to match, and a method with no suggested level turns the row back into an ordinary activity. L1 is still refused outside Post-Training, though phase applicability already keeps L1 methods out of the other two | 17 Dec, owner | **Preview** |
| v5.36 | **Measure column removed** from all three tables, per the owner. **The passing percentage moved into the Level cell** rather than going with the column: `_lpActivationIssues` blocks publishing when a post-training, non-rating L2 assessment has no pass mark from 0 to 100, and L2 pass-rate reporting compares scores against it, so removing its only editor would have made those programs unpublishable with an error pointing at a field no longer on screen. It appears only on the rows that need it. The agenda's hand-built Measure cell was removed in the same change — left behind it would have run the In-Training row one cell wider than its header | 17 Dec, owner | **Preview** |

| v5.37 | **Manage Learning Methods is a full-width page with inline editing**, replacing the drawer for that one list. The drawer was fixed at `min(80vw,720px)` with an Add/Edit modal on top, which clipped the row buttons once the list grew to Name, Suggested Level, Phases, Learning Time, Status and Actions. Now: Lists → Manage List opens the list in place, with a back link, search, the inactive toggle, a row count, and one row editable at a time — name, level, the three phase checkboxes and the learning-time flag all change in the row, Save/Cancel on the row, Enter saves and Escape cancels. While a row is open the other rows' buttons are disabled and say why, and leaving a dirty row asks before discarding. Validation (name required, duplicate name, at least one phase) shows under the row instead of in a modal | 17 Dec, owner | **Preview** |
| v5.37 | **Built generically, so the other nine lists can follow.** The page renders from a `LIST_PAGE_COLS` column spec — a per-column `type` (`text`, `select`, `checks`, `bool`), a `view` for the read row and an editor built from the same spec. A list moves over by getting a spec and `page:true` on its `STABS` entry; a list without one keeps the drawer unchanged, so Deliverable Types, Positions, Venues, Delivery Method, Categories, Audiences, Departments, Program Types and Prerequisites are untouched by this change | 17 Dec, owner | **Preview** |

| v5.37b | **Rows on that page are live, not read-then-Edit.** Opening the list is the only click it takes to change something: every cell is its own control and saves itself. Name saves on leaving the field, level, phases and the learning-time toggle save on change; a rejected change re-renders, so the row always shows what the database holds. The three phases are tick boxes on every row, learning time is an on/off switch, and the row actions are two icons — activate or deactivate depending on state, and delete. Only a new row is still a draft with Save/Cancel, since a blank method cannot be written as you type it; while that draft is open the saved rows are frozen | 17 Dec, owner | **Preview** |

| v5.38 | **An activity can link more than one objective**, and the picker is open on every row rather than only on rows that measure something — including In-Training agenda rows, which carried no objective link at all before. The two blanket answers are now named: **All Learning Objectives** (replaces "Program-wide") and **Not applicable**. Nothing selected stays blank. Rows saved with a single `objectiveId` read as a one-item list | 17 Dec, owner | **Preview** |
| v5.40 | **Objectives picker:** individual options stay on one line and show an ellipsis when the label exceeds the available width. Checking All Learning Objectives or Not applicable disables every other choice until unchecked. Checking one or more individual objectives disables both blanket choices until the last individual objective is unchecked | 17 Dec, owner | **Preview** |
| v5.40 | **Learning Objectives layout:** each enabling objective sits on its own row under its terminal objective in view and edit modes. The card retains its compact row spacing and separators, with less padding beneath the last objective | 17 Dec, owner | **Preview** |
| v5.41 | **Training Design tables:** all phases share the same widths and preserve blank slots for non-applicable fields. The tables use Requirement, Timing (T−/T0/T+) and Mins, with activity counts and minutes in the phase headers | 17 Dec, owner | **Preview** |
| v5.41 | **Activity requirements:** None, Completion, Score (0–100%) and Rating (minimum and scale). Changing the rule clears its old thresholds. Breaks and meals have no selection. The rule is planning data and does not grade learners. Legacy L2 session reporting still has a separate pass mark in row actions because the shared database requires it for scored post-tests | 17 Dec, owner | **Preview** |
| v5.38 | **Completion column** added after Objectives on all three tables and on the agenda: None, Completion, Score, Rating. It records how an activity is judged done and is separate from the Kirkpatrick level, which records what it measures — a Score row is still an L2 row | 17 Dec, owner | **Preview** |
| v5.38 | **A new activity now lands at the bottom of the table.** Rows carry a `seq`, so the table reads in the order it was built rather than the order the stores are read in. Before this every plain activity sorted above every evaluation row, so a new one appeared mid-table, and a row that gained a level jumped down the table as it changed store. Rows saved without a `seq` keep their existing relative order and sit above newer ones, so no existing program is rearranged | 17 Dec, owner | **Preview** |
| v5.38 | **Fixed: a row moving between stores dropped its linked objective.** `_lpDesignTakeRow` never carried `objectiveId`, so changing a row's level — or, since v5.36, its method — silently lost the link. Objectives, completion criteria and `seq` now travel with the row. This was a live bug, not one this change introduced | 17 Dec | **Preview** |
| v5.38 | **One font size across the design rows.** The Level select, objectives picker, completion select and pass-mark input were at four different sizes | 17 Dec, owner | **Preview** |

**Cleanup owed when the other nine lists move over:** the drawer still carries its Learning Methods branches — the extra columns in `renderSelList` and the `ms-lm-*` fields in the Add/Edit modal. They are unreachable while `page:true` is set and are left in place as a working fallback; they should go when the drawer does, not before, since that modal is shared with the nine lists still using it.

**Still open — the remaining nine lists.** The owner chose Learning Methods first. Moving the rest over needs a column spec each (most are name-only, Venues has a type, Deliverable Types has the ID/CD flags) and a decision on where CSV import for Audiences and Departments lives on the new page.

**Open from the owner's UI review of 14 Dec, not yet built:** Method-first rather than Level-first input, pending a reading of how Level, Method and Measure currently relate.

**Still not built from the brief, each waiting on a decision:** Activity Type master list, the Required switch question, Material Design 3, and part labels vs a Module structure. See [Training Design Assessment](TRAINING_DESIGN_ASSESSMENT_2026-12-14.md) section 7.

**Before the next release to Live:** record the pre-release SHA, copy `preview/index.html` to `index.html` unchanged, and mark the rows above as released with the date.

---

## 1a. Trainer Checklist — pre-training rebuild (10 Dec 2026)

Approved by the owner in session on 10 Dec 2026. Built in Preview. **Both migrations were applied on 11 Dec 2026** via the Supabase SQL Editor and verified by read-back: 3 roster columns, 1 stamping trigger, template now 7 pre / 5 post items, title unchanged.

**The problem.** Sessions are confirmed at most five days before delivery, and the confirmed trainee roster often lands one or two days out. Five of the ten Pre-Training items were due at T-14 or T-7, so they were overdue the moment the session was confirmed and no trainer action could prevent it. The template also asked trainers to enroll participants (T-2) a day *before* the roster was confirmed (T-1). Manual waivers were retired on 1 Dec (`20261201053835`), so trainers had no way to record why an item was missed.

**The decision.** A pre-training checklist item is a readiness *confirmation* of work the published program already carries, not a production task. Lead times are set by how long a fix would take, not by ideal preparation time. Content production belongs to the Learning Program; publishing already certifies it.

**New Pre-Training items** — 7, replacing 10. Post-Training is unchanged.

| Item | Due | Roster-dependent |
| --- | --- | --- |
| Program Materials Accessible | T-3 | |
| ILT Session Created in LMS | T-3 | |
| Facilitator(s), Venue & Logistics Confirmed | T-3 | |
| Participant Roster Confirmed | T-1 | yes |
| Participants Enrolled in LMS | T-1 | yes |
| Materials & Attendance Sheet Ready to Headcount | T-1 | yes |
| Session Readiness Confirmed | T-1 | |

Dropped: Send Training Announcement and Send Final Participant Reminder (enrolling in the LMS ILT session notifies the participant, and neither item was verifiable). Confirm Target Participants and Confirm Participant Roster merged. Configure Assessments & Evaluation folded into the LMS session item.

**Migrations applied 11 Dec 2026** — both now in `supabase/migrations/`, rollbacks in `supabase/rollback/`:

| Migration | What |
| --- | --- |
| `20261210134500_standard_ilt_pre_checklist_rebuild` | Replaces the 10 Pre-Training template items with the 7 above; Post-Training untouched |
| `20261210134600_session_roster_confirmed` | Adds `roster_confirmed_on` plus server-stamped `roster_confirmed_at` / `roster_confirmed_by` to `training_sessions`, with trigger `trg_zz_stamp_roster_confirmation` |
| `20261211000500_reset_inflight_standard_ilt_checklists` | Rewrites items from the template for scheduled ILT checklists with **no recorded progress**. Applied 11 Dec; TS-2026-096 and TS-2026-101 now carry the 7 pre items with zero overdue |
| `20261211080000_switch_neo_session_to_standard_ilt` | Moves TS-2026-100 off the NEO template onto Standard ILT, carrying one completion across via an explicit task mapping. Applied 11 Dec; now 0 overdue |
| `20261211090000_retire_neo_checklist_template` | Points LP-2026-001 at the Standard ILT Checklist and marks the NEO template inactive. Applied 11 Dec |
| `20261211093000_fix_ts100_checklist_template_pointer` | Aligns TS-2026-100's session-level template pointer, which a trigger had silently reverted. Applied 11 Dec |

Both are live in the shared database, so the new template applies to any session created from now on, on **both** channels. The Roster received control and the Late roster timing exist only in the Preview build; releasing that build to Live needs no further migration.

**Preview code (v5.24)**

- The schedule milestone appears as a read-only first row of Pre-Training, *Training Implementation Created & Confirmed in LEAP*, carrying `confirmed_at`. Synthesised in `_tdcklBoardHtml` only — deliberately **not** added to `_tdcklItemsWithStatus`, so report closeout, the Overview widget and every other consumer are unaffected.
- A **Roster received** date on the Checklist tab header, written to `roster_confirmed_on`.
- A roster-dependent item whose roster date falls after its target reads **Late roster** instead of Overdue or Late. Timing only: status and the stored `deadlineMissed` flag are untouched, so nothing historical is rescored.
- Roster items are matched by task text in `TDCKL_ROSTER_TASKS`, the same approach as `_tdcklTemplateItemKind`. Renaming one of those rows in the template silently drops it out of the treatment.

**Scope of the template change.** `checklist_templates` is shared data; there is no preview-only copy of a template, so the rebuild applies to both channels at once. The owner accepted this explicitly. Completed and cancelled sessions are unaffected — a session snapshots its items at creation and a template edit never flows back. At the time of the decision only **3 scheduled sessions** had a checklist started — TS-2026-096 and TS-2026-101 (Standard ILT) and TS-2026-100 (New Employee Orientation). The two Standard ILT sessions were moved across on 11 Dec by `20261211000500`; both had zero recorded progress and now show 7 pre items with **no overdue rows**. TS-2026-100 was moved onto the Standard ILT Checklist on 11 Dec by `20261211080000`, after the trainer reported it plotted overdue: created 10 Dec for 18 Dec delivery, the NEO template's T-14 rows all landed on 4 Dec. It now shows 0 overdue. Her completion of *Review Session Plan & Materials* (11 Dec) was carried onto *Program Materials Accessible*; her tick of *Create / Confirm Training Implementation in LEAP* was dropped, since that row is now the automatic one read from `confirmed_at`. A completion carried across by migration has no completion event behind it, so it renders as **Self-reported** rather than On time — correct, but worth knowing.

**Do not rename the template.** `trainer_checklist_private.trainer_checklist_item_kind()` matches on the exact title `Standard ILT Checklist` to decide which items LEAP verifies itself. A renamed template, or a "v2" alongside it, silently turns the schedule row, Finalize Attendance, Finalize Assessment Results and Complete & Submit Training Report back into manual, self-reported items. A V2 was considered and rejected for this reason.

**Bug found 11 Dec 2026 — the template-drift Sync and Reset actions do not work.** `trg_protect_session_checklist` (migration `20261127080539`) rejects *any* change to `items` definitions, `template_id` or `template_title` on UPDATE for the `authenticated` role, with *"Use the checklist actions to change progress."* There is no carve-out for the sanctioned reset path, so `_tdcklResetToTemplate` and `_tdcklSyncTemplateFields` both fail from the application; the drift banner offers two actions that cannot succeed. Only the owner role can rewrite items, which is why `20261211000500` exists as a migration. Pre-existing and **not fixed** — a fix needs either a `SECURITY DEFINER` RPC for reset/sync, or a trigger carve-out that allows a definition rewrite when every item is still untouched.

**Second finding, 11 Dec 2026 — a program's Default Trainer Checklist never reaches sessions that already exist.** `public.validate_learning_program_delivery_dates()` (trigger `zzz_validate_learning_program_delivery_dates`) pins `checklist_template_id` on any UPDATE of a program-selected session whose `program_id` is unchanged: `new.checklist_template_id := old.checklist_template_id`. So changing a program's default checklist only affects sessions created afterwards, and a direct fix to an existing session is silently discarded — which is why `20261211093000` had to use `session_replication_role = replica`. Working as written, but it is not obvious from the UI, and anyone expecting a program-level change to repair sessions already on the calendar will be wrong.

**Channel-gate inventory (11 Dec 2026)** — what Preview shows and Live does not. All of it is one file; `window.LEAP_CHANNEL` is set on line 9 from the URL path, and these helpers key off it. Nothing here is a bug or a cache problem, and no amount of refreshing changes it.

| Gate | Held back from Live |
| --- | --- |
| `_lpRevOn()` | Guided Create Training wizard (`_lpWizOn`), review and publish workflow (`_lpInReview`, review banner, Submit for review), the **For Review** tab, In Review / Returned status badges, the approver checkbox in User Management |
| `_lpReqOn()` | Learning Requirements — step 4 of that wizard |
| `_cmpOn()` plus `Perms.canView` | Compliance module |
| `Perms.canView` | QA Calibration |
| `Perms.canView`, `_kbIsPreview` | Knowledge Base |

The database rules behind the review workflow were released and are enforced on Live as of 5 Dec, so Live currently **enforces approver-only publishing without showing the review interface**. That asymmetry is the strongest argument for releasing the `_lpRevOn()` gate first and on its own.

Releasing them is a **sequencing decision, not a fix**. The recommended order in section 2 still stands: Learning Programs redesign first, then Compliance once a real cycle has been run on Preview, then the December work. Each gate should be released on its own, with Live verified in between — not flipped together.

**Open, not built:**

- **Issue raised.** Deferred by the owner to a second pass. A per-item action with a reason, routed to the owner of the gap (program owner, admin/IT, or the requesting department), showing the item as *Issue raised* rather than Overdue while open, and **not** excusing the deadline. Two kinds were discussed: *blocked* (nothing to act on — clock stops) and *dependency* (chasing is the job — clock runs), with the template deciding which an item may be, not the trainer. This replaces the retired waiver; waivers are not to be reinstated.
- **Litmos course link** as a required field on the learning program, mandatory at publish, so *Program Materials Accessible* is verifiable and a missing course surfaces at development time. Agreed in principle.
- ~~New Employee Orientation template to be retired~~ — **done 11 Dec 2026.** LP-2026-001 now defaults to the Standard ILT Checklist and the NEO template is inactive (kept, not deleted: completed and cancelled NEO sessions hold their own snapshots, and the program FK is `ON DELETE RESTRICT`). The NEO-specific rows — new-hire and manager notices, the HR roster steps, site access — have no counterpart on the standard list and will not appear on future sessions; trainers can add them per session as custom items.
- **Lead-time reporting** — confirmation lead time (`training_date − confirmed_at`) and roster lead time by department, to replace checklist compliance as the headline measure. Note `confirmed_at` latches at the *first* confirmation and is never re-stamped, so a session confirmed and later moved out looks better than it was; `checklist_schedule_history` holds the date changes if both numbers are wanted.

---

## 2. Built, awaiting release

**Released to Live on 2026-12-05.** Everything in the table below went out together as one file copy, at the owner's instruction ("publish to live now so we can see what else we need to really work on"). Verified loading on Live with a clean console.

**The three release migrations were applied on 2026-12-05 and verified.** Report edit rights, reopen and recording-exemption decisions, admin-only checklist templates and L1 targets, the Target Audience publish check, and approver-only publishing are now enforced on Live as well as Preview. Verified by reading `pg_get_functiondef` and `pg_policies` back: no `is_preview_request` remains in any of the five functions or three policies.

Compliance, QA Calibration and the Knowledge Base remain preview-only; they are gated in `Perms.canView` and were unaffected.

| Versions | What | Built |
| --- | --- | --- |
| v5.19r – v5.19v | Learning Programs redesign — editing via a header Edit button, new create form with readiness strip, minor-revision logging folded into Edit, readiness card and collapsible sections, self-led programs listing modules with estimated time | 16 Nov 2026 |
| v5.19w – v5.19z | **Compliance module** — compliance rule per program family, compliance cycles, reporting by department / cluster / supervisor with CSV import, ILT attendance feeding compliance. **Entirely absent from Live** | 18 Nov 2026 |
| v5.20a – v5.20b | Compliance rule follows the audience; Learning Programs review and publish workflow, with programs locked while in review | Nov 2026 |
| v5.20f | SME observation ownership (co-facilitator as owner), single authoritative session closure rule, report SLA alignment | 2 Dec 2026 |
| v5.20g | Training Calendar weekly sub-view with real times; sub-views renamed Monthly / Weekly / Training Hours; untimed sessions in an all-day strip | 3 Dec 2026 |
| v5.20h | SVG icons restored on the Session Progress stepper | 3 Dec 2026 |
| Navigation | Learning Library under Learning Management, followed by Training Operations, Quality Assurance, Administration, and Resources. Existing Learning Program routes and workflows retained | 3 Dec 2026 |
| Library overview | White summary cards use the latest catalog version per program. Tabs surface current programs, current contributions, pending reviews, and discontinued programs. Recently Updated is a sort option. Add Training opens the existing Learning Program setup | 3 Dec 2026 |
| Shared layout | Sticky global tools and record breadcrumbs, with a separate workspace header for module identity and primary actions. See [Conventions](CONVENTIONS.md#action-hierarchy) | 3 Dec 2026 |
| Create Training | New, saved and editable drafts share three equal-width cards on wide screens: Training Details, Target Audience and Training Materials. The third card contains the folder, resource list and instructor-led checklist settings. The setup stepper uses checkmarks for completed steps and numbers for pending steps. Requirement details appear in the current workspace or its Help drawer. The action row below the cards uses chevrons for step navigation. Draft creation requires a title, delivery type and category. Program Ownership and publishing controls are in Review & Publish | 3 Dec 2026 |
| v5.22 / v5.23 Objectives | A Terminal Learning Objective and Enabling Learning Objectives at the top of Training Design, as reference — not linked to anything by obligation. Each carries a hidden stable id. An evaluation row says which objective it measures, shown under the activity name rather than as a tenth column; an evaluation measuring nothing stated reads Program-wide. Review & Publish gains an objective coverage card — covered / no evidence, plus a count of evaluations measuring nothing stated — which is **advisory and never blocks publishing** | 5 Dec 2026 |
| Training Design | Phase tables align Activity, Duration, Learning Method, Kirkpatrick Level and Completion Criteria. Previously saved multiple methods stay until replaced. Pre-Training offers days-before presets. Post-Training has a scan-friendly table with an Add/Edit form inside the same section. It starts with activity name and Kirkpatrick level, then shows relevant evaluation fields, timing and completion. It offers 30-day increments from 30 to 180 days after training. L2 offers the existing evaluation types, and L3 activities offer existing follow-through methods and a responsible person. Selecting Other requires a description. Session assessments and evaluations require a Kirkpatrick level. Break and Lunch default to 15 and 60 minutes and count toward scheduled duration. Activity evaluation details, timing and criteria are planning values. Evaluation Settings and Learning Resources remain in Training Design. | 4 Dec 2026 |
| v5.21 Training Design | **One workspace.** Evaluation Settings is retired as a screen; its L2 / L3 / L4 items are now rows in the Pre-Training, During Session and Post-Training tables, stored exactly where they were so session inheritance is unchanged. Shared column order: Activity · Level · Method · [Evaluator] · Measure · [Due] · Required · Duration. Level is optional — blank means an ordinary activity; setting it converts the row into an evaluation item. The phase a row sits in sets the existing flags (L2 in Pre = pre-test, During = post-test, Post = retention; L3 before or during = baseline, after = follow-through). Measure holds the passing percentage (L2) or the target (L4). Multi-select Learning Methods restored. Breaks stay in scheduled duration and are excluded from net learning time. Kirkpatrick tones are now L1 green, L2 blue, L3 purple, L4 yellow. Required and Evaluator are planning fields. L1 targets are organization-wide and live in Settings → Default L1 Targets; the per-program target card is removed. No migration | 5 Dec 2026 |
| Contributors & Facilitators | The Add Contributor dropdown groups eligible roster members and directory SMEs and reveals contact fields in the same dialog when Add new SME is selected. Roster members can receive Design and Develop tags and one roster member can be selected as Training Owner. Directory SMEs receive the SME tag automatically. Row actions open in an overlay. The existing Main contributor rule applies for publishing. Add Facilitator also uses one dropdown for roster members, directory contacts, and Add new facilitator. Existing people require an accreditation date. New contacts complete the contact and accreditation fields. Edit Accreditation can update status, expiry and notes | 4 Dec 2026 |
| v5.41 Training Details & Contributors | **Compliance Classification retired as a field.** The Category carries it: the existing Regulatory Compliance and Enterprise Compliance categories classify the program; any other category is simply not tracked in Compliance Management, and nothing on screen is ever labelled Non-Compliance. The Categories list itself is unchanged. Nothing extra is stored — `_lpCategoryClass()` matches the category name (normalised for case and spacing) through `LP_CATEGORY_CLASS_NAMES`, so **renaming either category in Settings means updating that constant**. `learning_programs.compliance_classification` is no longer written and stays as history. No migration. **Default Trainer Checklist** is gone from Training Details — an instructor-led session gets the one standard checklist automatically; the field stays on Program Information for the rare case of more than one active template. **Contributors & Facilitators:** the Add Contributor Training Owner toggle now works (it was a 1px input with no label, so the visible track was dead); Training Owner is a tick box on the row instead of a Yes/No radio, and while an owner is set every other box is greyed out — untick the owner to free the column; ending or removing the owner asks who takes over, choosing from the contributors already on the training; a Training Owner is now required to publish; Effective From / To can be changed by anyone who can manage contributors while the program has no delivered sessions (admin-only, with a reason, once it does); Add Contributor and Add Facilitator moved from the section header to a blue text button under the list, matching + Add TLO and + Add activity | 18 Dec 2026 |
| v5.42 Training Design methods | **Multiple Learning Methods per row again.** v5.35 had reduced the Method column to one dropdown as a side effect of making the method drive the Kirkpatrick level; a topic genuinely uses several methods, so it is back to the same checkbox popover the Objectives column uses, with each method's level shown beside its name. **One level per row still.** A row IS its level in storage (L2 in `assessments`, L3/L4 in `evaluation_config`, the rest in the phase plan) and the levels need different fields, so the first level-carrying method in Settings order sets the row's level. A second method that measures at a different level is kept on the row and **flagged under the cell** (“Measured at L2. Manager Observation (L3) measures elsewhere — add as its own row”) rather than dropped. The flag is advisory and does not block publishing. Also fixed: a during row showed N/A for its level unless the method name contained “assessment” or “evaluation”, even when Settings tagged it — the level now reads from the method's Suggested level alone. Method × phase (the same method measuring at L2 in-session and L3 later) is **not** handled; the owner sets one level per method in Settings for now. No migration | 18 Dec 2026 |
| v5.43 One L2 pass mark | **The Requirement score is the pass mark.** An L2 row had two: the visible Requirement → Score % (`completionThreshold`) and a separate “session reporting pass mark” (`passingScore`) reachable only from the row's three-dot menu. The Measure column that used to show the second one was dropped earlier, so it went invisible while still blocking publication — a designer could type 85% on the row and still be told the row needed a pass mark, with the error naming neither the row nor where to click. The Requirement score now feeds `passingScore`, which is what Attendance & Performance grades against; the hidden menu action and its dialog are removed. A post-test set to Completion rather than Score records its scores without a pass or fail, and no longer blocks publishing. Legacy rows carrying only `passingScore` read as Score with that number, so nothing is lost. No migration | 18 Dec 2026 |
| v5.44 Objectives wrap, searchable row pickers | **Learning Objectives wrap.** TLO and ELO fields were single-line inputs, so a full objective scrolled out of sight and could only be read by dragging the caret. They are auto-growing textareas now — one row when short, as many as the sentence needs, no scrollbar; Enter is suppressed so an objective stays one sentence. **Row pickers are searchable (UI standard B1).** The Method popover gets a sticky search box — 26 methods is past the ~7 where scanning works — and the options scroll under it. **Evaluator rebuilt.** It was a native `<input list>` combo, the one control on the row rendering in the browser's own style rather than the app's, which B1 rules out. It is now the same popover Method and Objectives use, with search, the standard L3 roles, a “None” option and a pinned “Use ‹what I typed›” so a name outside the list is still allowed; the datalist is gone. Also per B1, all three pickers now close on Escape or a click outside — previously one stayed open until another opened or the page re-rendered. Known deviation kept for consistency: the popovers are 300–400px rather than matching the field width, as the existing Objectives picker already was. No migration | 18 Dec 2026 |
| v5.45 Save failure fixed, errors readable and sticky | **Root cause.** Saving a program failed with `violates check constraint "learning_programs_levels_valid"`. The database requires a `method` on every L3 row and a `measure` on every L4 row; Training Design had stopped collecting either — the unified Method column writes `methods` (ids) and never the `method` text an L3 needs, and the Measure column that filled `measure` was removed from the table earlier this month. Rows saved empty and the database refused them. Both are now derived from what the row already holds: the chosen method's name (or the activity name) for L3, the activity name for L4. The readiness strip uses the same derivation, so the strip and the save agree. **Errors now stay until closed.** Error and warning toasts no longer fade after 1.8 seconds — they wait, with a close button, and wrap to as many lines as they need; success and info are unchanged. **Errors are in plain language.** `_dbRuleMessage` maps each database rule LEAP relies on to a sentence naming the part of the form to fix, plus permission, duplicate and offline cases. An unrecognised error still shows its raw text rather than a wrong guess. No migration | 18 Dec 2026 |
| v5.46 One Edit dialog for a contributor | Edit is now the only place a contributor's row is changed. It held the contribution tags alone, with effective dates behind a second menu item (“Change effective dates”) and ownership behind a third — three ways in to change one person. All three are in the Edit dialog now: Contributions, Effective From / Effective To, and a Training Owner switch that names the current owner and transfers ownership when ticked. The dates accept any value, past or future, for anyone who can manage contributors — the v5.41 admin gate on backdating is removed, since recording a hand-over late is ordinary work rather than a correction; the change is still written to the Audit Log. The separate date dialog and menu item are gone, as is the search box that sat over two checkboxes. Effective To still cannot precede Effective From. No migration | 18 Dec 2026 |
| v5.47 Method menus stayed open (fix) | Shipped and fixed same day. v5.44's search row carried `display:flex` on `.lp-mmenu.has-srch`, which outranks `.td-viewmenu{display:none}` on specificity, so every Method menu in the table rendered open at once instead of only the one clicked. `display` now belongs to the open state only: `.td-viewmenu-wrap.open .lp-mmenu.has-srch{display:flex}`. | 18 Dec 2026 |
| v5.50 L1 is an ordinary level | **The special case is gone.** L1 rows now live in `evaluation_config.l1Items`, the same shape L3 and L4 use, so an L1 row is added, named, moved, reordered, given a timing and removed exactly like any other row, in any phase, and a program may hold more than one. Deleted rather than rewritten: the fixed single row, the hardcoded name, the three refusal toasts, and six `phase!=='post'` guards. **`evaluation_config.l1` stays a boolean** mirroring `l1Items.length` — the stored JSON keeps the type the `learning_programs_levels_valid` constraint and every existing session snapshot already expect, so there is **no migration**. Old programs fold forward in `_lpEvalConfig`: `l1Requirement` becomes the first item, a bare `l1:true` becomes one item, and an untitled row takes its name from the list. Verified against four fixtures (old bare, old `l1Requirement`, new `l1Items` across two phases, empty). **CSAT/NPS untouched** — they come from the training report and `l1_targets`, neither of which reads `evaluation_config.l1` | 18 Dec 2026 |
| v5.49 L1 survey row reads from the list | The Post-Training L1 row no longer carries a hardcoded name. `_lpL1MethodName()` returns the active Learning Method whose suggested level is L1 — currently **Training Feedback** — and the row's title, its Method cell, `_lpDesignEvalMethod`, `LP_DESIGN_EVAL_METHODS.l1` and the row-move pack all read it. Renaming that method in Settings › Lists › Learning Methods renames the row. If the list has no active L1 method the row falls back to the old literal so it can never render nameless. **CSAT/NPS left alone on purpose** — those targets are per program family and the survey itself is a session-level link, so placing them is a separate piece of work. No migration | 18 Dec 2026 |
| v5.48 Unsatisfiable L1 blocker (fix) | Shipped and fixed same day. v5.42 changed `_lpAgendaRequiresLevel` to demand a Kirkpatrick level whenever an agenda row's method carries a suggested one. `lpAgendaMethod` deliberately refuses to put **L1** on an agenda row — L1 is the post-training reaction survey for the whole program (`evaluation_config.l1`), not a row's level — so a row whose method is tagged L1 asked for a level the app would never set, and “Agenda item N needs a Kirkpatrick level” blocked the save with no action the designer could take to clear it. The two rules now read the same: a level is required for L2, L3 and L4 only. Choosing an L1 method on an agenda row also now says why the level stays blank instead of doing it silently. Also recorded: the Learning Methods list was reduced to the owner's eleven on 18 Dec (`20261218110000`) and the 19 Demonstration agenda references folded into Presentation / Demonstration (`20261218110100`); both applied and verified against their backup tables — 23 rows carried either method before, 23 carry the merged one after, 129 agenda rows before and after. | 18 Dec 2026 |

**Recommended release approach:** three separate releases — Learning Programs redesign, then Compliance (after one real cycle is run on Preview), then the December work. Releasing 184 KB at once makes it impossible to attribute a failure to a change.

---

## 3. Approved, not built

Decisions the owner has made. Implementation pending.

### Permissions and organizational scalability

Nine decisions taken on 2026-12-03:

| # | Decision |
| --- | --- |
| 1 | A second LEAP administrator will be appointed. **Paused** — not yet assigned |
| 2 | Training reports and participant records readable by: those assigned on the record, the subject, anyone above them in the reporting chain, Reports Viewers, administrators |
| 3 | Evaluation stays open rather than bounded by hierarchy, but each evaluation records the evaluator's basis: supervisor of record, skip-level, or delegated |
| 4 | The accountable leader still owes their evaluation; a skip-level evaluation is additional and does not discharge it |
| 5 | A reassessment after revision becomes the score of record; the original is retained and shown as a visible review chain |
| 6 | Developmental evaluations are added as a purpose, visible but excluded from KPI scoring. Scope: observations of craft tied to a session or deliverable. Broader behavioural coaching stays in the separate coaching tool |
| 7 | Approving a Learning Program and publishing it are **one act**, a single capability |
| 8 | **Amended 2026-12-05 — softened, not retracted.** Self-approval stays **allowed**: the owner can approve their own submission. What is kept from the original decision is the **written reason**, which is required when a program is self-approved and shows on the program record and in the audit log. The server-side *block* is dropped. Rationale: the Director is the right approver for many programs; a hard block on a two-approver team adds ceremony without adding traceability, while the reason is what you want on record if a mandatory program ever went out without review. **Do not build the blocking version** |
| 9 | Senior Lead teams are modelled as **formal reporting lines**, not a separate grouping concept |

Approved direction: capability stays driven by assignment plus a small set of flags (expect twelve to fifteen across the application, not sixty). Permission templates are a **setup convenience only** — a button that sets a known group of flags — never a stored role consulted at runtime. Job titles must not appear in logic.

### Other approved items

- **Stable IDs on Learning Program agenda items** — recommended and accepted in principle; do before anything references a module
- **Align `is_in_my_downline` with dated `reporting_lines`** — do before adding hierarchy layers
- **Scheduled database export** to the owner's OneDrive `Back Up` folder, daily at 02:00 Asia/Manila, 30 days retained. Not yet set up
- **Learning Pathways** — approved direction for departmental curricula, onboarding journeys, and structured learning sequences. Implementation and navigation are deferred. See [Architecture](ARCHITECTURE.md#learning-management).
- **Training Design Stage 2 — the Evaluation Matrix.** Model agreed 5 Dec: evaluations carry a free-text name mapped to a fixed dimension, which implies the Kirkpatrick level; checkpoints belong to the evaluation; the measure is family-level. Needs two migrations (an evaluation series ID, and stable IDs on agenda items) and has four open questions. Full spec: [Training Design Stage 2](TRAINING_DESIGN_STAGE2.md). **Do not ship the matrix UI before the series ID exists**

---

## 4. Proposed / undecided

**Do not build these.** They are under discussion.

- **Global notifications** — assess notification sources, visibility and read state before introducing a bell.
- **Learning Pathways implementation model** — assess whether existing compliance rules can support ordered sequences with optional steps.
- **Ownership field** — recommendation is to keep `owner_department_id` and retire the binary `ownership` flag. Not decided. Note that `ownership` is currently display-only: no KPI, report, compliance or filtering logic reads it
- **Whether a curriculum may pin a specific program version** rather than a family — affects the reference shape, so decide before building
- **Role-based "My Workspace" landing page** — recommended to validate against observed usage first
- **IT recovery contact** for Supabase and GitHub — paused

---

## 5. Known issues and limitations

### Operational

- **No automated database backups.** Supabase is on the free plan. Treat destructive operations as unrecoverable until the scheduled export exists
- **Single administrator.** One person holds LEAP admin, Supabase project access and GitHub access. A second administrator and an IT recovery contact are approved but not yet in place
- **No separate test database.** Live and Preview share one Supabase project
- **No automated tests.** All verification is manual; see `AGENTS.md` section 10

### Technical

- **Agenda items have no stable identity.** `{topic, duration, part}` in a positional array. Nothing can safely reference a module of a program
- **Two definitions of the reporting hierarchy.** The application resolves scope from dated `reporting_lines`; the database function `is_in_my_downline` resolves from `supervisor_id` only. Latent today, will diverge as layers and transfers increase
- **Job titles are read in logic in about 22 places** — KPI eligibility, scorecard role mapping, trainer and designer rosters, supervisor eligibility, default workload. Adding a new position requires code changes. This, rather than the permission model, is what blocks organizational expansion
- **Version copy drops `components` server-side.** Both `lp_start_new_version` and `replace_learning_program` insert `components` as `'[]'` *even when "copy content" is ticked*, so the Training Design plan was being lost on every new version. v5.21 carries it forward from the client after the RPC returns, which closes the hole for Preview; **the RPCs themselves still need fixing, and that is a migration awaiting the owner's approval**
- **The phased activity plan is not in `program_info_snapshot`.** The session snapshot carries the agenda and evaluation settings but not `components`, so a minor revision — which edits the version row in place — can change a running session's Pre/Post plan under it. Deferred with the session-inheritance review
- **Seven duplicate element ids** exist between the Program Information card and the guided draft Training Details view (`lp-desc`, `lp-resource-url`, `lp-add-person`, `lp-add-start`, `lp-prereq-chips`, `lp-pick-prereq`, `lp-pick-res-prereq`). Verified **latent**: the two views never render together, and `_lpCapturePageFields` is the only consumer. Left unchanged rather than risk the field-capture path; fix when either view is next reworked
- **No interface for deleting a training session.** Removal requires a database operation
- **Session workflows differ by date.** Program-linked sessions from 1 Dec 2026 use the newer ILT flow; older sessions keep the previous one. Both must keep working
- **Some older programs have a null ownership value** — the field became mandatory from v5.02 onward

### Housekeeping

- A few stale sessions exist from earlier testing
- The owner's project folder previously drifted out of sync with this repository. **This repository is the source of truth for application code**

---

## 6. Change log convention

Add an entry here when something is released, decided, or discovered. Newest first, dated, one line each. Keep it short — detail belongs in the relevant document, not in this list.

| Date | Change |
| --- | --- |
| 2026-12-05 | **Learning Objectives (v5.22) and objective linking + coverage (v5.23)** built on Preview. Objectives verified end to end by the owner: authored, saved, reloaded, intact, with their hidden ids kept and the phase plan surviving beside them in `components`. **Still untested: setting `objectiveId` on an evaluation row and the resulting coverage card** |
| 2026-12-05 | **Session inheritance extended** to carry `seriesId` onto a session's L3 and L4 working records. Identity only — no completion, compliance or enforcement change. Not yet proven end to end: the next session created from a program is the test |
| 2026-12-05 | **Evaluation series IDs applied.** Every evaluation item now carries a stable `seriesId` that survives revisions and new versions. 26 items backfilled, 0 duplicates. Stage 2's load-bearing prerequisite is done |
| 2026-12-05 | Training Design Stage 2 model agreed and written up: [Training Design Stage 2](TRAINING_DESIGN_STAGE2.md) |
| 2026-12-05 | Three release migrations applied and verified: report editors and admin locks, audience levels and departments, review-and-publish workflow. The November rules are now enforced on Live |
| 2026-12-05 | **Released to Live**: the November backlog plus the v5.21 Training Design workspace, as one file copy. Rollback: `git checkout 783bb86 -- index.html`. The three release migrations remain pending, so the new rules are not yet enforced |
| 2026-12-05 | Decision 8 of 3 Dec (block self-approval server-side) **softened** by the owner: self-approval remains allowed, but a written reason is required and shown on the record. The block is not to be built |
| 2026-12-05 | v5.21b: Training Design made editable outside the guided wizard. The wizard is Preview-only by construction, and v5.21 had removed the Evaluation Settings editor it replaced, so a release would have left the Live channel with no way to edit L2/L3/L4 at all. Verified on a published program with the wizard off |
| 2026-12-05 | Confirmed Compliance is already hidden on Live (`Perms.canView` gates it to the preview channel, v5.19x). No release work needed to keep it off Live |
| 2026-12-05 | v5.21 shipped to Preview after a navigation regression was found and fixed. Removing the Post-Training drawer left five live references to its state outside the deleted block; one of them, `_lpFinishOpenPostActivity`, is called by `lpWizGo` on every wizard step change, so a single ReferenceError made the whole application unresponsive. **Lesson for the next agent: when removing a feature, grep every identifier WITHOUT truncating the output — a `head -20` hid the remaining call sites** |
| 2026-12-05 | Training Design built as one workspace (v5.21); Evaluation Settings retired as a screen with storage unchanged; Preview only |
| 2026-12-05 | Handover from Codex reviewed. Baseline `79f624d` verified: Preview-only, Live and database untouched |
| 2026-12-03 | Learning Library navigation implemented for Preview. Learning Pathways deferred and separate Learning Resources module dropped from scope |
| 2026-12-03 | Agent documentation added: `AGENTS.md` and `docs/` |
| 2026-12-03 | Profile guard repaired after cost-column drop; redundant trigger removed |
| 2026-12-03 | Nine permissions decisions taken; Learning Management framework assessed |
| 2026-12-02 | Facilitation cost removed from application and database; released to Live |
