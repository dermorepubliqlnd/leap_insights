# Handover — 2026-12-05

Written by Claude at the end of a long session, for whichever agent picks this up next.
**Read [`AGENTS.md`](../AGENTS.md) in full first.** This file covers only what that one,
[`STATUS.md`](STATUS.md) and [`TRAINING_DESIGN_STAGE2.md`](TRAINING_DESIGN_STAGE2.md) do not.

---

## 1. Where things stand, in one paragraph

Three weeks of backlog went to **Live** today, together with the new Training Design workspace.
Four migrations were applied to the production database and verified. Preview carries two further
features — Learning Objectives and objective-to-evaluation linking — that are **not** on Live.
The next piece of work is the evaluation layer: dimensions, checkpoints, and a restructured
Program Setup flow. It is designed and not built.

## 2. Applied to the database today — all verified, all reversible

| Migration | What it did |
| --- | --- |
| `20261205120000_release_p1_2_p1_6_report_editors_admin_locks` | Report edit rights and admin-only settings now enforced on Live |
| `20261205120100_release_lp_audience_levels_departments` | Target Audience publish check enforced on Live |
| `20261205120200_release_lp_review_publish_workflow` | Approver-only publishing enforced on Live |
| `20261206090000_eval_series_ids` | Every evaluation item carries a stable `seriesId`; 26 backfilled, 0 duplicates |
| `20261206100000_session_eval_series_ids` | A session created from a program inherits those ids on `l3_followups` / `l4_results` |

Each was dry-run in a rolled-back transaction before being applied. Rollbacks are in
`supabase/rollback/`; none of them touches data.

**Not yet proven end to end:** no session has been created from a program since the last one.
The next session created is the real test — check its `l3_followups` carry a `seriesId`.

## 3. On Preview but NOT on Live

- **v5.22 Learning Objectives** — a TLO and ELOs at the top of Training Design, reference only.
  Verified by the owner: authored, saved, reloaded, ids kept.
- **v5.23 Objective linking and coverage** — an evaluation row says which objective it measures;
  Review & Publish shows coverage. The owner linked two rows successfully; the coverage card
  itself has not been looked at.

Release is a file copy of `preview/index.html` over `index.html`. **Do not do it without the
owner's explicit, specific approval.**

## 4. Three traps that cost time today

**One.** Removing a feature left five live references to its state **outside the block that was
deleted**. One of them ran on every wizard step change, so a single ReferenceError made the whole
application unresponsive — not just the new screen. The grep that should have caught it was
truncated with `head -20`. **Grep every identifier without truncating the output.**

**Two.** `learning_program_used_content_lock` raises when `assessments` or `evaluation_config`
differs from the saved row on an in-use active program. Triggers fire **alphabetically**, so any
trigger that modifies those columns must be named to sort *after* it — see
`trg_lp_zz_eval_series_ids`. Name it earlier and ordinary saves start failing with "This change
needs a new program version."

**Three.** The guided wizard is Preview-only by construction (`_lpWizOn` → `_lpRevOn` → channel).
Anything built only inside it does not exist on Live. v5.21 removed the old Evaluation Settings
editor and would have shipped a Live channel with no way to edit L2/L3/L4 at all.

## 5. The immediate next task

**Two data-shape changes, agreed in principle, not built. Do these before anyone enters real
objectives — they are nearly free now and expensive once there is data.**

1. **Multiple TLOs, with ELOs nested and numbered `ELO 01.03`.** Today's model assumes one TLO and
   a flat ELO list. Real programs have several terminal objectives.
2. **An evaluation maps to SEVERAL objectives.** Today `objectiveId` is singular. A picking-and-
   packing assessment legitimately covers two ELOs.

Objectives already carry stable ids, so both are additive rather than a rebuild.

## 6. Open questions — do not guess these

| # | Question |
| --- | --- |
| 1 | The owner's edits to the canonical dimension list (seeded set in `TRAINING_DESIGN_STAGE2.md` §3) |
| 2 | A proposed six-step Program Setup flow adds **Learning Objectives** and **Evaluation Plan** as their own steps — but drops **Learning Requirements**, which is a built, approved module binding a compliance rule to a program family. Where does it go? |
| 3 | Checkpoint timing: the proposed design uses fixed columns (Pre / During / Post / +30 / +60). The owner has asked for custom offsets. Claude's standing recommendation is checkpoints as a list on the evaluation, with the grid kept as a read-only view |
| 4 | A "Reassess (Post)" column in the proposal overlaps the +30 / +60 columns ambiguously |
| 5 | The proposed mockup uses a green chrome palette. LEAP is Soft Navy `#203B60` with blue primary. Changing it affects every screen and should be a deliberate decision, not one arriving through one mockup |
| 6 | Does any KPI count **fully-closed** sessions? If so, a session deliberately left open for a 90-day checkpoint will not count in the quarter it was delivered |
| 7 | Level 3 is one rating for the whole session, not per learner. The owner wants per-learner measures prioritised |

## 7. Small things left undone

- The written-reason prompt for self-approval (decision 8, softened 5 Dec) is not built. Until it
  is, self-approval leaves only the `review_self_approved` flag and the audit log.
- L1 has no `seriesId` — it is a boolean, not a list. Promote it to an item list first if reaction
  results ever need comparing across checkpoints.
- Seven duplicate element ids exist between the Program Information card and the guided draft
  Training Details view. Verified **latent**: the two views never render together.
- `components` is still absent from `program_info_snapshot`, so a minor revision can change a
  running session's phase plan underneath it. Harmless today because nothing on a session reads it;
  fix it before sessions start reading the plan.
- Three console errors, `Create trainer evaluation failed`, seen on Preview at 11:50 on 5 Dec.
  Unrelated to this work. Unexplained.
- **The owner is still the only active administrator.** A second administrator and an IT recovery
  contact are both approved and unassigned.
