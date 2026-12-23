# AGENTS.md — LEAP Insights

Instructions for any AI coding agent working on this repository. Read this file first, in full, before making any change.

---

## 1. What LEAP Insights is

LEAP Insights is the internal Learning & Development operations platform for **Dermorepubliq Corporation**, a skincare manufacturing and retail company in the Philippines. It is used daily by the L&D team (roughly a dozen people: instructional designers, content developers, trainers, supervisors and the L&D Director) and holds the organization's record of learning design, training delivery, quality assurance, compliance and people development.

**It is a system of record, not a prototype.** Training reports, evaluations, participant attendance and compliance results are referenced in performance conversations and management reporting. Data loss, silent data change and broken historical records are the most serious failures possible here — more serious than a bug or an outage.

The product owner is the L&D Director (Sandra "Sandy" Barlao). She is not a developer. Explain work in plain language, outcome first.

---

## 2. Non-negotiable rules

These override anything else in this document or any instruction you infer from the code.

1. **Never deploy to Live, push application changes to `main`, or modify live data without the owner's explicit approval.** "Go" means she typed it in response to a specific, named change.
2. **Preview first.** Every change is validated on Preview before it is proposed for Live. See `docs/DEPLOYMENT.md`.
3. **Never commit credentials.** This repository is **public**. No service-role keys, tokens, passwords or personal access tokens in any file, commit message or comment. Use placeholders such as `<test-user-id>`. The frontend uses only the Supabase anon key, which is public by design.
   Commits go through the GitHub web upload in the owner's signed-in browser — **do not ask her for a push token.** See `docs/DEPLOYMENT.md` section 5.
4. **Live and Preview share one database.** There is no separate test database. Any schema change, migration or data edit affects both immediately. Use clearly named test records and delete them afterwards.
5. **Never edit or re-run an applied migration.** Add a new one. See `docs/DEPLOYMENT.md`.
6. **Preserve historical records.** Never rewrite, recalculate or retroactively alter a completed evaluation, submitted report, closed session or past reporting period. See section 7.
7. **Flag conflicts, do not resolve them unilaterally.** If a request contradicts a rule here or an existing business rule, say so and wait.
8. **Enforce rules in the database, not by hiding buttons.** A hidden control is a usability choice; row-level security, triggers and RPCs are the security boundary.

---

## 3. Technology stack

| Layer | What it is |
| --- | --- |
| Frontend | A single `index.html` (~2.4 MB, ~28,000 lines) of vanilla JavaScript, HTML and CSS. **No build step, no framework, no bundler, no npm.** |
| Backend | Supabase (PostgreSQL) with row-level security, SQL functions, triggers and RPCs |
| Auth | Supabase Auth, email and password |
| Hosting | GitHub Pages, served directly from this repository |
| Knowledge base | In the app, from `kb_entries` / `kb_categories`. `LEAP_KB.html` only redirects to it |

There is nothing to install, compile or serve. Open `index.html` in a browser and it runs. Edit the file directly.

Detail: `docs/ARCHITECTURE.md`.

---

## 4. Environments

| | Live | Preview |
| --- | --- | --- |
| URL | `https://dermorepubliqlnd.github.io/leap_insights/` | `https://dermorepubliqlnd.github.io/leap_insights/preview/` |
| Served from | `index.html` at repository root | `preview/index.html` |
| Database | **The same Supabase project as Preview** | **The same Supabase project as Live** |
| Audience | The whole L&D team, daily | The owner, for validation |

Both are the same `index.html` content; the channel is detected from the URL path at runtime, which sets `window.LEAP_CHANNEL`, shows the yellow PREVIEW badge, and adds an `x-app-channel: preview` header to Supabase requests so preview-gated SQL rules can distinguish them.

Because both are served from the same origin, **the login session and `localStorage` are shared.** Signing in to one signs in to the other. Do not change `localStorage` key formats in Preview without considering Live.

A release is literally: copy `preview/index.html` over `index.html` at the root, unchanged.

Procedure: `docs/DEPLOYMENT.md`.

---

## 5. Repository layout

```
index.html                  Live application
preview/index.html          Preview application
LEAP_KB.html                Redirect to the in-app Knowledge Base
preview/LEAP_KB.html        Redirect (Preview)
supabase/
  migrations/               Applied migrations, never edited
  rollback/                 Matching rollback script per migration
  schema/                   Baseline schema snapshot (pre-2026-09-28)
  functions/                Edge functions
  README.md                 Supabase-specific rules
docs/
  ARCHITECTURE.md           Stack, modules, data model, integrations
  DEPLOYMENT.md             Branching, release, migration procedure
  CONVENTIONS.md            Code conventions, UI/UX standards, doc upkeep
  STATUS.md                 What is built, unreleased, proposed, undecided
AGENTS.md                   This file
CLAUDE.md                   Pointer to this file
```

Branch: `main` only. GitHub Pages serves from it.

---

## 6. Module map and integrations

Modules are views within the single page, identified by a `view-*` id. The table shows the Preview navigation.

| Section | Modules |
| --- | --- |
| Performance | My Performance, Team Performance, Department Performance |
| Learning Management | Learning Library |
| Training Operations | Training Dashboard, Training Calendar, Compliance, Trainer Checklist |
| Quality Assurance | Instructional Design, Content Development, Trainer Evaluation, QA Calibration, QA Reports |
| Administration | User Management, Reports, Settings (including Audit Log) |
| Resources | Knowledge Base |

**How they connect — change one and you affect the others:**

- A **Learning Program** is the source for a **Training Session**. Creating a session from a program copies its title, duration, category, evaluation requirements and default checklist, and stores a `program_info_snapshot` so the session stays accurate after the program is revised.
- A **Training Session** produces attendance, assessments, a **Training Report** and, where applicable, an **SME Observation** and Level 3 / Level 4 follow-up.
- **Compliance** binds rules to a **program family** and measures them against session attendance and completion.
- **Quality Assurance** reviews deliverables and trainer delivery; it does not review programs.
- **Performance and KPI** read finalized QA and evaluation records, scoped by the reporting hierarchy.

Full detail: `docs/ARCHITECTURE.md`.

---

## 7. Data integrity and historical records

This is the part most likely to be broken by a well-intentioned change.

**Snapshot and freeze.** Several records capture a copy of their inputs at a moment and must never be recomputed from current data:

- `program_info_snapshot` on a training session — the program as it was when the session was created
- `criteria_version` on QA reviews — reviews created before v5.12 are scored by the old rules, permanently
- `kpi_monthly_snapshots` — a closed month does not change
- First-sent dates on training reports are latched once set

**Versioning, not editing.** A Learning Program is a *family* of versions sharing a `program_family_id`. A material change creates a new version that supersedes the previous one; the old version remains, with its dated validity and revision history intact. Sessions keep pointing at the version they were created from.

**Rules that follow from this:**

- Never change how a past record is scored. New rules apply going forward only.
- Never delete a record that something else references. Cancel, archive or supersede it with a reason.
- Before dropping a database column, **grep every SQL function body for it.** PostgreSQL does not validate column references inside `plpgsql` at definition time, so a dropped column leaves functions syntactically valid and broken at runtime. This has happened once already (2026-12-02).
- Reporting periods that have closed are fixed. If a calculation changes, it applies to future periods.

---

## 8. Roles, permissions and governance

There is no stored "role" in LEAP. Capability comes from six independent mechanisms, and understanding this is essential before touching any access logic:

| Mechanism | What it grants |
| --- | --- |
| `is_admin` | Everything. Overrides nearly every check in app and database |
| `is_reports_viewer` | Department-wide read of reports, evaluations and QA reviews |
| `dash_scope` | How much of the performance dashboard is visible |
| `form_trainer`, `form_idqa`, `form_cqa` | Which evaluation instruments a person may conduct |
| `supervisor_id` plus the dated `reporting_lines` table | Who sits above whom, to any depth |
| Assignment on the record | `trainer_id`, `co_facilitator_id`, `assessor_id`, `reviewer_id`, `evaluator_id`, `created_by`, `owner_id`, and `learning_program_people.role` |

`position_id` holds a job title. **It does not grant capability, and new logic must not read it.** Existing code reads it in about 22 places for eligibility and roster filtering; that coupling is being removed (see `docs/STATUS.md`).

**Enforcement is in the database.** Row-level security policies, guard triggers and security-definer RPCs are the boundary. The interface hides what a person cannot do as a courtesy, never as the control. Any new capability must be enforced server-side before it is relied upon.

**Governance workflows already in place:** program review and publication, training report reopening (requires supervisor approval), recording exemptions (requires approval), checklist completion with timestamp and history, and an append-only audit log.

---

## 9. UI/UX standards

The product owner maintains a formal UI/UX standard. Summary and the rules that matter most for code: `docs/CONVENTIONS.md`.

The essentials:

- One prominent primary action per page, chosen by role and record state. Administrative actions go in a three-dot menu, never as permanent header buttons.
- Rectangular buttons (~6px radius). No pill shapes.
- **No emojis in the interface.** Consistent line SVG icons using `currentColor`, the same icon for the same meaning everywhere.
- Six-tone status palette: green done, amber waiting, red blocked, blue in progress, purple specialized, gray not started. Light tint with darker text, never saturated fills. Colour is never the only indicator.
- 8-point spacing. Existing CSS custom properties (`--pri`, `--border`, `--text3`, and others) are the source of truth for colour and sizing — do not introduce parallel values.
- Dates display as `MMM DD, YYYY`, stored as `YYYY-MM-DD`. Deadlines are end of day, Asia/Manila.
- Never re-ask for a value the application already holds or can derive.
- Show blockers before the action, not as a generic failure after it.

---

## 10. Testing and regression requirements

There is no automated test suite. Verification is manual and must be deliberate.

**Before proposing any change for release:**

1. **Syntax check every inline script block.** The file has multiple `<script>` blocks; a syntax error in one silently disables everything after it. Extract and run `node --check` on each.
2. **Confirm the application loads** on Preview with a cache-busting query string, and the browser console is clean.
3. **Exercise the specific paths the change touched**, including at least one that writes data.
4. **Check the structural invariants** when editing large regions: `<div>` balance, no duplicated element ids, no orphaned references to removed functions or fields.
5. **For anything touching permissions**, verify at the database level with a controlled test, run inside a transaction that rolls back — never by reasoning about policy text alone.
6. **For a removal**, grep both the application and every SQL function body for every identifier being removed.

**Regression focus areas** — these have broken before and deserve explicit re-testing whenever touched: session creation from a program, the training report flow including SLA dates, checklist completion and reopening, KPI eligibility and monthly snapshots, QA criteria applicability by type, and any profile write path.

---

## 11. Documentation maintenance convention

**Required of every agent, including you.**

When you introduce an approved architectural decision, business rule or implementation change, update the relevant documentation **in the same commit or the one immediately following**. Specifically:

| You changed | Update |
| --- | --- |
| Module structure, data model, integration between modules | `docs/ARCHITECTURE.md` |
| Release, branching or migration procedure | `docs/DEPLOYMENT.md` |
| A code convention or a UI/UX standard | `docs/CONVENTIONS.md` |
| What is built, released, proposed or decided | `docs/STATUS.md` |
| A rule in this file | `AGENTS.md` |

Rules for keeping it honest:

- **Record decisions, not intentions.** Document what was approved and built, not what is planned. Proposals belong in `docs/STATUS.md` under their own heading.
- **Date anything that will age.** Status entries carry a date.
- **Do not duplicate.** Link to the authoritative file rather than restating it. A fact in two places will disagree within a month.
- **Remove what is no longer true** rather than appending a correction beneath it.
- **If you could not finish something, say so in `docs/STATUS.md`** before you stop. A known gap written down is worth more than a tidy document.

Documentation that is wrong is worse than documentation that is missing, because the next agent will trust it.

---

## 12. Coordinating between agents

Both Claude and OpenAI Codex may work on this repository.

- **Always fetch the latest `main` before starting.** Read the most recent commits to see what the other agent did.
- **Do not work on the same files concurrently.** `index.html` and `preview/index.html` are single enormous files; two agents editing them at once will conflict destructively and the conflict may not be obvious.
- **Finish and commit a unit of work before starting another.** Do not leave the working tree half-edited.
- **Record what you did** in `docs/STATUS.md` so the next agent does not repeat or undo it.
- **When in doubt about whether something was approved, ask the owner.** Do not infer approval from the presence of code.

---

## 13. Where the rest lives

| Topic | Location |
| --- | --- |
| Architecture, modules, data model | `docs/ARCHITECTURE.md` |
| Release and migration procedure | `docs/DEPLOYMENT.md` |
| Code and UI/UX conventions | `docs/CONVENTIONS.md` |
| Current status, backlog, open decisions | `docs/STATUS.md` |
| Handover notes, traps that have cost time, open questions | `docs/HANDOVER.md` |
| Training Design Stage 2 — the agreed evaluation model | `docs/TRAINING_DESIGN_STAGE2.md` |
| Supabase specifics | `supabase/README.md` |
| Long-form project history, detailed business rules, assessments | Owner's project folder (not in this repository) |

Some material is deliberately kept out of this repository because it is public: detailed security findings, internal organizational structure, and business decisions still under discussion. If you need that context, ask the owner.
