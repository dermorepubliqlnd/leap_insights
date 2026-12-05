# Training Design — Stage 2: the Evaluation Matrix

**Status: approved in principle, not built. Written 2026-12-05.**
Read `AGENTS.md` first. Stage 1 is built and live — see [Status](STATUS.md).

This document is the agreed model for how a Learning Program says *what it will measure*. It
settles the decisions taken on 5 December and marks the ones still open. Build from this, not from
chat history.

---

## 1. Why this exists

Stage 1 gave Training Design one workspace with three phase tables. It made the plan editable in
one place. It did not make the plan **readable as a measurement strategy**, and it cannot support
comparative reporting, because nothing in the data says that a pre-test and a post-test measure the
same thing.

The payoff of Stage 2 is one sentence: **LEAP can show learning gain and retention per program
without anyone hand-matching assessments.** Baseline 58% → Day 0 89% → Day 30 85%, computed, not
assembled by someone in a spreadsheet.

That is only possible if the database knows those three results belong to one measure. Everything
below exists to make that true.

---

## 2. The four layers

Each answers exactly one question. Define once; reference everywhere else.

| Layer | Question | Owns |
| --- | --- | --- |
| **Objectives** (TLO / ELO) | What will the learner be able to do? | The promise the program makes |
| **Evaluation** | What are we measuring, and how? | Name, dimension, method, passing score, evaluator, assessment link, linked objective |
| **Checkpoints** | When do we measure it? | Baseline / During / Day N — one row each, with its own timing |
| **Training Design** (Stage 1) | What is the experience, in order? | Sequence, placement, learning activities, duration |

The phase tables built in Stage 1 stay exactly as they are. They become the **sequencing** layer:
you pull checkpoints into a phase and arrange them among the ordinary learning activities.

---

## 3. Evaluation dimensions — the rule that protects reporting

**The dimension list is FIXED. The name is free text.**

An evaluation carries a name in the team's own language, mapped onto a closed dimension:

> **Compliance Adherence** · Business Results · L4 · Performance Measurement

The name travels with the program. The dimension travels with the reporting. An open dimension list
would quietly destroy cross-program comparison — three designers would invent three names for the
same thing and nothing would roll up. (Owner's decision, 5 Dec, correcting an earlier suggestion to
make the list editable.)

### The canonical set

| Dimension | Kirkpatrick level | Typical methods |
| --- | --- | --- |
| Training Reaction | L1 | Survey / questionnaire |
| Knowledge | L2 | Knowledge assessment |
| Skills | L2 | Skills assessment, observation |
| Confidence | L2 | Self-assessment |
| Commitment | L2 | Self-assessment, survey |
| Workplace Behaviour | L3 | Supervisor observation, third-party assessment, self-assessment |
| Business Results | L4 | Performance measurement |

**Consequence worth stating plainly: the dimension implies the Kirkpatrick level.** Designers never
pick a level again — they say what they are measuring and LEAP derives it. This removes a field,
removes the mismatch risk, and removes an argument at review.

The one thing designers must learn: **Skills** means in the room; **Workplace Behaviour** means on
the job. A line of helper text carries that.

---

## 4. Checkpoints

A checkpoint is one occasion on which an evaluation is taken. Checkpoints belong **to the
evaluation**, as a list you add to — not to a fixed grid of columns.

- Offsets are arbitrary. Day 7 and Day 45 must be as easy as Day 30.
- A baseline is **optional**. A standalone post-training evaluation is valid.
- Several checkpoints may share a dimension; several evaluations may too (a leadership program can
  hold separate self-assessments for coaching proficiency and feedback proficiency).
- Each checkpoint carries its own detail — passing score, evaluator, assessment link — **inline on
  the expanded row**. Ticking a box in one place and configuring it in another recreates the
  two-places-for-one-rule problem that Stage 1 removed.

### The matrix is a view, not the editor

A dimension × checkpoint grid is an excellent **read-only summary** of a program's measurement
strategy, and the right thing to put in front of a reviewer. It is a poor editing surface: a fixed
column set cannot hold custom offsets, and every program would carry dead columns.

Build the matrix as a view. Edit on the evaluation row.

---

## 5. Where each thing is owned

| Configuration | Evaluation layer | Training Design |
| --- | --- | --- |
| Evaluation name, dimension, level, method | Owns | References |
| Passing score / target, evaluator, assessment link | Owns | References |
| Baseline requirement, checkpoint offsets | Owns | References |
| Learning activities, discussions, tasks | — | Owns |
| Sequence, phase placement, delivery part | — | Owns |
| Duration | — | Owns |

Updating an evaluation updates everywhere it is referenced. Removing a checkpoint from a phase does
**not** delete it from the evaluation layer. Before publishing, flag any checkpoint configured but
never placed in a phase.

---

## 6. Data model and the two migrations

Stage 2 cannot be done without database changes. Both are load-bearing; neither is optional.

### 6.1 Evaluation series identity — the one that matters

Today an assessment is a row in `learning_programs.assessments` (jsonb) and an L3/L4 item lives in
`evaluation_config`. Nothing links a pre-test to its post-test.

**Done — applied 2026-12-05** (`20261206090000_eval_series_ids`). Every item in `assessments`,
`evaluation_config.l3.items` and `evaluation_config.l4.items` carries a `seriesId`, filled by a
trigger for new items and backfilled for the 26 that existed. Version copies carry the ID forward
unchanged, so a measure stays comparable across versions of a family.

The trigger is named `trg_lp_zz_eval_series_ids` so it fires *after*
`learning_program_used_content_lock`; otherwise that lock would see the added ID and refuse an
ordinary save on an in-use program. Regression-tested on a real in-use active program.

**L1 has no series ID.** It is a boolean on `evaluation_config`, not a list. If reaction results
ever need comparing across checkpoints, L1 needs promoting to an item list first.

### 6.2 Stable IDs on agenda items

Already an approved, unbuilt recommendation (see [Status](STATUS.md) §3). Pulling an evaluation into
a position in the agenda means referencing an agenda item, and agenda items are currently
`{topic, duration, part}` in a positional array with no identity. It stops being a nice-to-have here
and becomes a prerequisite.

### 6.3 Family, not version — settled 5 Dec

**An evaluation belongs to the program family, not the version.** Assessments and evaluation
settings are per-version today; leaving a measurement series per-version would break the comparison
chain the moment v2 is published, so v1 and v2 cohorts could never sit on the same line.

The *measure* is family-level. The *activity that delivers it* stays versioned. This follows the
existing precedent for L1 targets and `learning_program_people`.

---

## 7. Existing data

All 14 programs convert, with a best guess:

- Where the dimension is obvious from the existing type or method, assign it.
- Everything else lands in **Not Classified**.
- **Every auto-assigned dimension carries a marker** until the owner confirms it. Nothing is
  silently labelled.

Nothing is deleted. Conversion is additive.

---

## 8. L1 — decided 5 Dec

- **L1 targets are a KPI concern, not a program one.** No target-shaped field on the design page.
  Already done: the per-program target card was removed, and no program held its own targets, so
  nothing was stranded.
- **L1 activities are still plotted.** The post-training survey appears as a row in Post-Training
  like any other checkpoint.
- Organization-wide defaults stay in Settings → Default L1 Targets.

---

## 9. Reading it back

Two audiences, two shapes:

- **Designers** edit in the phase tables (Stage 1) and the evaluation rows (Stage 2).
- **Trainers and reviewers** read a **journey view** — what happens five days before, in the room,
  thirty days after. The existing evaluation timeline is the seed; extend it to all activities and
  make it the default view mode, with the tables as edit mode.

At Review & Publish, show a **coverage check**, not a field check: objectives with no activity,
activities with no objective, a behavioural program with no Level 3 plan, checkpoints configured but
never placed.

---

## 10. Still open — do not guess these

| # | Question | Why it blocks |
| --- | --- | --- |
| ~~1~~ | ~~May Stage 2 extend session inheritance?~~ **Answered yes, 5 Dec, and done** (`20261206100000_session_eval_series_ids`). Identity only. Completion rules and compliance remain closed |
| 2 | The owner's edits to the **canonical dimension list** | Seeded from the table in §3; production, warehouse, quality and support training may need additions |
| 3 | Does a checkpoint carry **its own evaluator**, or inherit the evaluation's? | Affects the shape of the checkpoint record |
| 4 | What happens to an **in-flight session** when its program's evaluation plan changes? | Touches the snapshot contract. Related to the known gap that `components` is absent from `program_info_snapshot` |

---

## 10a. The session lifecycle the owner described (5 Dec)

Captured from the owner directly; this is the target shape, not yet built.

- **Per learner first.** Pre-test, post-test and retention are already scored per participant and
  are where the value is. Level 3 is currently one rating for the whole session — making behaviour
  per-learner is wanted but is a later problem.
- **Checkpoints appear on the Training Calendar**, not as notifications. Trainers see what is due
  and follow through. There is no notification system and none is wanted here.
- **Results are entered back on the session**, by returning to it when a checkpoint falls due.
- **Two independent completion tracks.** "Delivery Complete" should mean the session was conducted;
  the batch's *journey* can still be open. The owner's words: "implementation done, evaluation not
  done yet." Today's `_tdSessionFullyClosed` already encodes this, but the interface does not say
  so — the distinction between Delivery Complete and Fully Closed is invisible.
- **A post-training page per batch**, listing each learner, whether they are still active, their
  checkpoint results, and an end date for the journey. This is where a leaver is tagged so one
  departure cannot hold a session open for ever.

> **Watch:** if any KPI counts fully-closed sessions, a session deliberately left open for a
> 90-day checkpoint will not count in the quarter it was delivered. Delivery metrics should count
> delivery; evaluation should be tracked separately. Not yet checked.

## 11. Order of work

1. ~~**Series ID migration**~~ — **done 2026-12-05.**
2. ~~**Session inheritance of the series**~~ — **done 2026-12-05.**
3. **Evaluation layer** — dimension, method, checkpoints, written into the existing stores.
3. ~~**Objectives**~~ — **done 2026-12-05** (v5.22 / v5.23). TLO and ELOs captured as reference; an
   evaluation points at one; coverage shown at Review & Publish, advisory only. The owner's call
   was that objectives are reference rather than an obligation to wire up — the link is optional on
   every row, and "Program-wide" is a valid answer.
4. **Agenda stable IDs**, then pull-into-phase and the publish-time coverage check.
5. **Comparative reporting** — the gain-and-retention view. The payoff.

Build order is also release order. Each step is Preview-first.

---

## 12. What this supersedes

Stage 1's "set a Level on a row to make it an evaluation" is replaced by "pull an evaluation in".
The phase tables, column order, Kirkpatrick tones, net learning time and multi-select methods all
survive unchanged. This is a refinement of Stage 1, not a rewrite of it.
