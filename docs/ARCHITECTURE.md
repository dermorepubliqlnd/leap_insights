# Architecture — LEAP Insights

Read `AGENTS.md` first. This file covers structure and data; procedure is in `docs/DEPLOYMENT.md`.

---

## 1. Shape of the application

LEAP is a **single-page application in one file**. `index.html` contains all markup, styles and JavaScript. There is no build step, no module system, no package manager and no server-side application code. The browser loads the file and runs it.

This is a deliberate constraint, not an accident, and it has consequences you must respect:

- **The file is large** (~2.4 MB, ~28,000 lines). Read the region you are changing; do not load the whole file when a targeted search will do.
- **Multiple inline `<script>` blocks.** A syntax error in one silently prevents every later block from executing, with no console error pointing at the cause. Always syntax-check each block after editing.
- **Global scope.** Functions and state are globals, prefixed by module (`_td` training delivery, `_lp` learning programs, `_idqa`, `_cqa`, `_sc` scorecard, `_kpi`). Follow the prefix convention; it is the only namespacing that exists.
- **No framework.** Rendering is `innerHTML` assignment from template literals, wired to global `onclick` handlers. Match the surrounding style rather than introducing a different pattern.

---

## 2. Data layer

### Read path

Reads are **synchronous against an in-memory cache**, populated in full at sign-in by `Cache.loadAll()`. Roughly 300 render call sites read from it. This is why reads are not `async`.

### Write path

Every mutation is **async, hits Supabase first, and only updates the cache on success**. A failed write therefore cannot leave the interface showing data that was not saved. Preserve this ordering in any new write.

### Field mapping

The database uses `snake_case`; the application uses `camelCase`. A single mapping layer (`_FIELD_MAPS`, with `rowToCamel` / `patchToSnake`) translates at the boundary.

**Important behaviour:** `_mapRow` silently ignores database columns that are not in the map. Adding a column to the database does not break the application, and the application will not see it until the map is updated. This makes additive migrations safe, and it also means a missing map entry is a silent failure rather than a loud one.

### Supabase objects

**Tables** (public schema) include: `profiles`, `positions`, `reporting_lines`, `learning_programs`, `learning_program_people`, `lp_prerequisites`, `learning_methods`, `l1_targets`, `training_sessions`, `session_participants`, `session_checklists`, `training_reports`, `sme_observations`, `evaluations`, `idqa_reviews`, `cdqa_reviews`, calibration tables, compliance tables, `pdp_items`, `scorecard_inputs`, `kpi_settings`, `kpi_targets`, `kpi_monthly_snapshots`, `department_kpi_snapshots`, `committed_projects`, `audit_log`, `kb_categories`, `kb_entries`, plus lookup tables (venues, modalities, deliverables, categories, audiences, departments, program types, PH holidays) and settings tables.

**Helper functions:** `is_admin()`, `is_reports_viewer()`, `is_in_my_downline(target)`, `can_edit_training_report(session)`, `can_edit_training_session(trainer, co, creator)`, `is_preview_request()`.

**RPCs:** `global_search`, `assign_training_session_batch`, `replace_learning_program`.

**Guard triggers** exist on `profiles`, the compliance tables and the calibration tables. Some tables carry optional-load handling in `Cache.loadAll` so a table added by an unapplied migration does not block sign-in.

Authoritative list and rules: `supabase/README.md`. Baseline schema: `supabase/schema/`.

---

## 3. Core data model

### Learning Management

**Learning Library** is the Preview module for standardized, reusable Learning Programs. Individual records remain **Learning Programs**. The existing `#learning-programs` route, record deep links, and `learning_programs` table continue to identify them. Published Learning Programs remain the source for program-linked training sessions.

**Learning Pathways** is planned for departmental curricula, onboarding journeys, and structured learning sequences. A pathway will reference existing Learning Programs and standalone activities. Program records remain shared, and session creation stays in the existing scheduling workflow. The navigation will gain Learning Pathways when the functionality is available.

Learning resources stay with their Learning Program through its Program Folder and existing resource links. No separate Learning Resources module is planned.

### Learning Programs — a family of versions

The single most important modelling decision in LEAP.

A Learning Program is not one row. It is a **family** of version rows sharing a `program_family_id`, each pointing at the version it supersedes via `supersedes_program_id`, with `version`, `revision`, `revision_history`, `effective_from` and `effective_to`.

Consequences:

- **References point at the family, not the version.** `prerequisite_program_ids` holds family IDs. Compliance rules bind to family IDs. Anything new that references a program should do the same, so the reference survives a revision.
- `replace_learning_program` creates the next version and carries forward ownership, audience, prerequisites and learning resources. People and L1 targets are **family-level**, not version-level.
- A session records which version it came from and keeps a snapshot of it.

Program content lives in JSON columns: `components`, `agenda`, `delivery_parts`, `allowed_modalities`, `assessments`, `evaluation_config`, `learning_resources`.

Preview uses a `training_design_phases` entry in `components` for Pre- and Post-Training activities and agenda activity planning fields on a program version. The existing `agenda` drives session scheduling, including breaks, and the existing evaluation configuration drives assessment requirements.

#### Training Design as one workspace (v5.21, 2026-12-05)

Evaluation Settings is retired **as a screen**. Its items are now rows inside the three Training Design phase tables, beside ordinary activities. **Storage is unchanged**: L2 items stay in `assessments`, L3 and L4 stay in `evaluation_config`, and the session-creation trigger reads those two and nothing else, so session inheritance is untouched and no migration was involved. The merged view adds only a `phase` key, plus planning-only `title`, `minutes` and `required` keys.

The phase a row sits in carries meaning, and maps onto flags that already existed:

| Row | Phase | Stored as |
| --- | --- | --- |
| L2 | Pre-Training | pre-test — `pre=true, post=false` |
| L2 | During Session | post-test — `post=true` |
| L2 | Post-Training | retention test — `post=true, retention=true, retentionDays=Due` |
| L3 | Pre-Training / During Session | baseline — `timing='baseline'` |
| L3 | Post-Training | follow-through — `daysAfter=Due` |
| L4 | any | result measure — `daysAfter=Due` |
| L1 | Post-Training | the post-training survey — toggles `evaluation_config.l1` |

A row with no Kirkpatrick level is an ordinary activity and stays in `components`. Setting a level converts it into the matching evaluation item; removing the row removes it from its store and clears the level's `enabled` flag when it was the last one.

**L1 targets are organization-wide**, set in Settings under *Default L1 Targets*. The per-program target card was removed on 2026-12-05 at the owner's request; no program held its own targets at the time, so nothing was stranded. The `l1_targets` table still accepts a `program_family_id`, but nothing writes one.

Breaks are counted in the scheduled session duration and excluded from **net learning time**.

Stage 2 replaces "set a level on a row" with an evaluation layer that owns what is measured and when, leaving these tables as the sequencing surface. See [Training Design Stage 2](TRAINING_DESIGN_STAGE2.md).

> **Known limitation.** `agenda` items are `{topic, duration, part}` objects with **no identifier**. A module can only be addressed by its position in the array, so nothing can safely reference one. Adding stable IDs is an approved recommendation — see `docs/STATUS.md`.

### Training Sessions

Types: ILT, VILT, Self-led, External, Ad-hoc. Statuses: Tentative, Upcoming, In Progress, Delivery Complete, Cancelled.

Internal sessions are created from an active Learning Program, which supplies title, duration, category, evaluation requirements and the default checklist, and is captured in `program_info_snapshot`. Batch codes are assigned server-side.

Sessions carry distinct people fields — `trainer_id`, `co_facilitator_id`, `created_by`, `owner_id` — plus guest-name fallbacks for people who are not system users. **Accountability follows the named role, not whoever performed the action**; report ownership is bound to `trainer_id` and must stay that way.

Sessions linked to a program and starting on or after **1 December 2026** use the newer ILT setup and progress flow. Older sessions keep the previous workflow. Both must keep working.

### Session closure

A session is **Fully Closed** only when all of these hold:

- status is `completed`
- a training report exists and is submitted or approved
- Level 3 and Level 4 requirements are complete
- the SME observation is complete, where one is required
- Live: no checklist close-out items remain. Preview (v5.68): every planned post-training activity and L2 follow-up test is done or marked not needed; the checklist no longer counts

This is implemented by one authoritative function. **Do not add a second closure calculation.** An earlier duplicate that omitted the SME check was removed for exactly this reason.

### Evaluations and QA

- **Trainer Evaluation** — 10 criteria, 1–5 scale, conducted live or from a recording. Flow: Draft → Finalize → Pending Acknowledgement → trainer response → Acknowledge.
- **ID QA / CD QA** — 2/1/0 scale. Non-applicable criteria are hidden rather than marked N/A. Criteria applicability is driven by deliverable or content type.
- **`criteria_version`** freezes scoring. Version 1 records are scored by the pre-v5.12 rules permanently. New rules apply only to new records. Never retro-score.

### Hierarchy

Two representations, and they must agree:

- `profiles.supervisor_id` — the current relationship
- `reporting_lines` — effective-dated history (`profile_id`, `supervisor_id`, `effective_from`, `effective_to`)

Performance and KPI views resolve scope using the line in force on the date being asked about, so a transfer does not rewrite a past period. Chain walking supports unlimited depth with cycle protection.

> **Known inconsistency.** The database function `is_in_my_downline` resolves from `supervisor_id` only, while the application uses dated lines. Aligning them is an approved recommendation — see `docs/STATUS.md`.

---

## 4. Module integration map

```
Learning Program (family, versioned)
    │  supplies title, duration, category, evaluations, checklist
    │  snapshotted onto the session at creation
    ▼
Training Session ──► Attendance ──► Assessments
    │                                   │
    ├──► Training Report (SLA tracked)   │
    ├──► SME Observation (when required) │
    └──► L3 / L4 follow-up               │
                 │                       │
                 ▼                       ▼
            Compliance              Performance / KPI
       (rules bind to program    (reads finalized QA and
        family; measured from     evaluation records, scoped
        attendance + completion)  by reporting hierarchy)

Quality Assurance reviews deliverables and trainer delivery.
It does not review Learning Programs.
```

**Change-impact rules of thumb:**

- Touching Learning Programs affects session creation and compliance rules.
- Touching session closure affects the calendar, the dashboard, reporting and KPI coverage.
- Touching evaluations or QA affects performance scores and KPI coverage.
- Touching `profiles` affects everything, because capability and hierarchy both live there.

---

## 5. Preview channel mechanism

`window.LEAP_CHANNEL` is set in `<head>` from the URL path. A path containing `/preview/` sets it to `preview`, which:

- adds `html.is-preview`, showing the yellow PREVIEW badge and changing the page title
- adds the header `x-app-channel: preview` to Supabase requests

SQL rules read it via `current_setting('request.headers', true)::json ->> 'x-app-channel'`, wrapped as `is_preview_request()`. This allows a database rule to apply to Preview only until it is released, by a separate `_release` migration that removes the gate.

**This is the only isolation that exists.** The data is shared.
