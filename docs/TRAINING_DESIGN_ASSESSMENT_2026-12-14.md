# Training Design Enhancement — Independent Assessment

**For:** Sandra Barlao · **Date:** 14 Dec 2026 · **Status:** assessment only, nothing implemented
**Assessed against:** `preview/index.html` at `e6380cd`, `supabase/migrations/`, `docs/TRAINING_DESIGN_STAGE2.md`

---

## 0. The headline

**Stop before building any of this. There is a live data-loss defect in the current Preview build
that the proposal would trigger constantly.**

In-Training evaluation settings are not stored on the agenda row. They are stored separately in
`components.training_design_phases.during[]`, and matched back to their row by a **content
signature** — part number + topic text + duration + sorted method ids (`_lpAgendaPlanningKeys`):

```js
const signature = JSON.stringify([Number(a.part||1), (a.topic||'').trim(),
                                  _lpMinutes(a.duration), [...(a.methods||[])].sort()]);
```

Change any one of those four things and the key no longer matches, so the saved evaluation,
criteria and level details for that row are orphaned. Reproduced against the real key function:

| Designer edits an In-Training row | Evaluation settings |
| --- | --- |
| Renames the topic | **lost** |
| Changes the duration | **lost** |
| Adds or removes a learning method | **lost** |
| Moves it to another part | **lost** |
| Touches nothing | kept |

`_lpAgendaRow` persists only `{topic, duration, part, methods?, required?}` — the in-memory
`design` object on the row is dropped on save, so the signature map is the only store.

The proposal asks for inline editing, reordering and expandable row settings — in other words, for
designers to do the exact four things in that table all day. **Agenda stable IDs stop being
item 4 in the Stage 2 build order and become item 0.** Nothing else here should be built first.

This also explains any report of "my evaluation settings disappeared" that has been put down to a
save bug.

---

## 1. What already exists and should be reused

Most of the proposal is closer than it looks. Verified in code:

| Proposed | Already in LEAP | Note |
| --- | --- | --- |
| Pre / In / Post phase tables | Yes (v5.21) | Full-width, inline-editable |
| Kirkpatrick colours L1 green, L2 blue, L3 purple, L4 yellow | Yes (v5.21) | Already your chosen palette |
| Column order ending in Duration | Yes | `Activity · Level · Method · [Evaluator] · Measure · [Due] · Required · Duration` |
| Learning objectives with permanent internal ids | Partly | **One** TLO + flat ELO list, each with a stable id (`crypto.randomUUID`) |
| Objective selection on an evaluation row | Yes (v5.23) | Shown under the activity name; "Program-wide" is valid |
| Objective coverage check, advisory | Yes (v5.23) | On Review & Publish, never blocks |
| Relative pre/post timing | Yes | `daysBefore` / `daysAfter`; Pre offers day presets, Post offers 30–180 in 30s |
| Breaks in scheduled time, out of learning time | Yes (v5.21) | Break 15m / Lunch 60m defaults |
| Activity master list | Partly | `learning_methods` in Settings → Lists — see §4 |
| Multi-select learning methods | Yes | Restored in v5.21 |
| Per-row Required switch | Yes | Planning field only, carried through saves |
| Evaluation series identity for comparative reporting | Yes | `seriesId`, 26 items backfilled 5 Dec |

**Reuse, do not rebuild.** The genuinely new work in this proposal is smaller than the document
suggests: multiple TLOs, the Design Summary bar, an activity-type layer, and module grouping.

**Nothing to remove for §2.** There is no left-hand navigation or guide panel on Training Design.
The Help drawer is toggled by the Help button and carries content for Training Details and
Contributors only — `LP_DESIGN_GUIDE` does not exist. That item in the brief describes the mockup,
not LEAP.

---

## 2. Recommendations I agree with

**Design once, implement many times.** This is already the architecture's intent — snapshot-on-write,
family-level versioning, session inheritance. The proposal is consistent with it rather than a
departure, which is why most of it fits.

**Multiple TLOs with nested ELO numbering.** Today's single-TLO shape is a real limitation: a
program with two distinct terminal outcomes has to cram them into one sentence. The storage is
`components.training_objectives` with per-ELO stable ids already, so this is a shape change inside
jsonb and **needs no migration**. Numbering must stay derived from position while the id stays
permanent — your instinct in §4 is correct and the current code already honours it.

**Evaluation configured on its activity, not re-encoded on a separate page.** This is exactly what
v5.21 did when Evaluation Settings was retired as a screen, and it was the right call.

**Relative rather than calendar timing at design level.** Already true, and essential for
multi-batch programs. Keep it.

**Advisory, not blocking, coverage checks.** Agreed and already built that way. An objective does
not always need a formal assessment, and a hard block would teach people to game it.

**Planned learning hours must not become credited learning hours.** Agreed, and the separation is
real today: Training Hours reporting reads the **session's** `durationHours`, not the program's
plan. Guard it — see §5.

---

## 3. Recommendations I would modify

### 3.1 The Design Summary — right idea, one dangerous number

The summary is worth building. But "Scheduled session duration" in the mockup collides with a field
that already exists and already means something specific.

`lpSaveDraft` already derives the program's duration from the agenda:

```js
if(totalMinutes!=null){ patch.durationMinutes=totalMinutes;
                        patch.durationHours=Number((totalMinutes/60).toFixed(2)); }
```

And on a **session**, `durationHours` means *hours per training day* unless `durationBasis==='total'`
— a rule standing since Phase J and read by Training Hours reporting, the calendar and reports.

**Recommendation:** the Design Summary is a **display** computed from the plan. It must write
nothing. Specifically, pre-training and post-training minutes must never reach `durationHours` or
`durationMinutes`. In your worked example that is 80 minutes of pre and post time; folded in, it
would inflate the program from 3h00 to 4h20 and overstate training hours across every report that
reads it. Show all four numbers, write only the In-Training total, and label the others clearly as
planned participant time.

### 3.2 Activity Type — one list, not two

`learning_methods` already exists as an editable master list (Presentation, Role Play, …), and
breaks are modelled as two reserved methods, `lm_break` and `lm_lunch`, not as a type.

Your proposed Activity Type list overlaps it heavily but is not the same question. Method = *how
it is taught*. Type = *what the row is*. Adding Activity Type as a third list beside Learning
Methods and Delivery Method risks three overlapping vocabularies and designers guessing which to use.

**Recommendation:** extend the existing `learning_methods` list with two columns — a suggested
Kirkpatrick level and a flag for whether the row counts as learning time — rather than creating a
new list. Breaks then stop being a special case and become list-driven, which is what you asked for
in §7 when you said to avoid hardcoding. If on reflection Type and Method really are two separate
decisions for your designers, say so and I will model both; but I would not assume it.

### 3.3 Module grouping — use the structure you have

LEAP already groups agenda rows by `part` (`deliveryParts`, multi-part sessions, per-part dates).
Your §10 question is whether a Module grouping would conflict. It would: two grouping concepts over
one list, and part already carries real scheduling meaning.

**Recommendation:** allow an optional **label** on a part ("Module 1 — Coaching Fundamentals") rather
than introducing modules as a new structure. Optional for short programs, as you wanted, and nothing
downstream changes.

---

## 4. Recommendations I would challenge

### 4.1 Section 11 assumes a capability that does not exist

Your table gives Learning Requirements "determines which evaluations must be completed or passed"
and "establishes how completion is determined". It does not do that today, and is not close to it.

Step 4 is `['comp','Learning Requirements','Required training rule']`. It writes `lp_requirements`:
`required_type`, `scope_kind`, `department_ids`, `level_ids`, `recurrence_months`, `deadline_kind`.
That is **who must take this program and by when** — the compliance rule. It holds nothing about
activities, evaluations or passing.

So the question "should the Required switch live in Training Design or Learning Requirements" has a
hidden premise. There is no completion-rules engine to move it to. Building one is a module-sized
piece of work, not a field relocation.

**Recommendation:** keep Required in Training Design as the planning flag it already is, and
**rename it** — it currently reads as a promise the system does not keep. Your own §11 lists four
distinct meanings (required for completion / before attendance / to pass / optional). Until a
completion engine exists, the honest label is "Expected", or a tooltip stating it is a design
intention and not enforced. Deciding between the four meanings is premature while none is enforced.

### 4.2 Material Design 3 conflicts with your own standards

§13 asks for pill-shaped buttons, Material switches, circular icon buttons and soft cards. Your
`ui-ux-standards` skill is what every other LEAP page is built to, and what the v5.25b/c modals were
just rebuilt against last week.

Applying MD3 to Training Design alone gives you two visual languages in the same five-step wizard —
step 2 in house style, step 3 in Material. That is worse than either choice made consistently.

**Recommendation:** treat the visual direction as a separate decision from this enhancement. Either
update the standards first and roll MD3 out deliberately, or build Training Design to current
standards now. Do not let a page-level redesign become an accidental fork of the design system. Your
own §13 instinct — "whether any proposed changes should eventually become reusable application-wide
UI components" — is the right one; the answer is that it must be application-wide or not at all.

### 4.3 "Design Summary at the top, horizontally" — check it against the long case

Reasonable for the example shown. For a program with 4 TLOs, 14 ELOs and 25 activities, a fixed top
summary plus a collapsed objectives card pushes the first activity table well below the fold, and
the summary is least interesting precisely when the plan is longest.

**Recommendation:** build it as proposed but make it **sticky and collapsing to a single line** on
scroll, so the totals stay visible without holding the space. Cheap, and it removes the trade-off.

---

## 5. Impact on existing records

| Area | Impact | Note |
| --- | --- | --- |
| Published programs | None if objectives stay additive | Single-TLO data must read correctly as TLO 1 after the multi-TLO change — needs a read-time shim, not a backfill |
| In-flight sessions | **Already exposed** | `components` is absent from `program_info_snapshot`, so a minor revision can change a running session's plan underneath it. This is Stage 2 open question 4 and it is not new to this proposal |
| Version copy | **Still broken server-side** | `lp_start_new_version` and `replace_learning_program` insert `components` as `'[]'` even when "copy content" is ticked. v5.21 patches it client-side; the RPCs need a migration |
| Training Hours reporting | At risk only if §3.1 is ignored | Reads session `durationHours` |
| Training Reports, calendar | No impact | They read session data, not the program plan |
| Compliance | No impact | `lp_requirements` is untouched by this work |
| Permissions | No change needed | Edit rights already resolve via owner / reporting line / admin |

**Migrations required:** stable IDs on agenda items (the §0 fix). Everything else in this proposal
fits inside existing jsonb. The version-copy RPC fix is separate and already pending your approval.

---

## 6. Recommended sequence

Dependency-ordered, each step Preview-first and independently releasable.

1. **Agenda stable IDs + migrate the signature-keyed `during[]` data onto them.** Fixes live data
   loss, and unblocks reordering and inline editing. Nothing else should go first.
2. **Multiple TLOs with nested ELO numbering.** No migration; read-time shim for single-TLO data.
3. **Design Summary as display-only**, with the write-guard in §3.1.
4. **Activity-type layer on `learning_methods`** (suggested level + counts-as-learning-time).
5. **Optional part labels** for module grouping.
6. **Evaluation layer and checkpoints** — Stage 2 §3–4, unchanged by this proposal.
7. **Comparative reporting** — the gain-and-retention view. The payoff.
8. **Visual language** — separately, application-wide, or not at all.

---

## 7. Decisions needed from you

| # | Decision | Why it blocks |
| --- | --- | --- |
| 1 | Approve the agenda stable-ID migration | Everything else waits on it |
| 2 | Activity Type: extend `learning_methods`, or two genuinely separate lists? | Decides whether designers face one vocabulary or three |
| 3 | Rename the Required switch, or build a completion-rules engine? | The switch currently promises enforcement that does not exist |
| 4 | MD3 application-wide, or keep current standards for now? | Determines whether step 3 matches steps 1–2 |
| 5 | Part labels for grouping, or a real Module structure? | A second grouping concept is hard to remove later |
| 6 | Canonical dimension list additions for production, warehouse, quality, support | Stage 2 open question 2, still outstanding |

Plus the three Stage 2 questions already open: checkpoint evaluator, in-flight session behaviour,
and whether any KPI counts fully-closed sessions in a way that a 90-day checkpoint would distort.

---

## 8. What I did not check

Stated plainly so it is not mistaken for coverage: I did not test Learning Pathways (not
implemented), Alpha Development QA, or Moodle integration — **there is no Moodle reference anywhere
in the codebase**, so §9's "existing Moodle-related workflows" are outside LEAP entirely and the
completion-evidence question in §9 has no implementation to assess yet.
