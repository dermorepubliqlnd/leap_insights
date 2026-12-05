# Pending migrations — NOT APPLIED

`supabase/migrations/` holds migrations that have been **applied** (see `AGENTS.md` §5).
This folder holds migrations that are **written and awaiting the owner's approval**.

Nothing here has been run against the database.

When the owner approves and applies one:

1. Move the migration into `supabase/migrations/` and its rollback into `supabase/rollback/`.
2. Change the `Date:` header line from `PENDING. **NOT YET APPLIED.**` to the date it was applied
   and who approved it.
3. Record it in `docs/STATUS.md`.

If a pending migration is rejected, delete it rather than leaving it here to be found later and
mistaken for work in progress.

## Currently pending — the December release package (2026-12-05)

Three migrations that remove the preview gate from rules already validated on Preview. They are
the database half of releasing the November work to Live; the other half is copying
`preview/index.html` over `index.html`.

**Apply the migrations first, then the file.** The reverse order leaves a window where the
interface expects rules that are not yet live.

| Order | Migration | Releases |
| --- | --- | --- |
| 1 | `20261205120000_release_p1_2_p1_6_report_editors_admin_locks` | Who may edit a training report; who may decide reopens and recording exemptions; checklist templates and L1 targets become admin-only |
| 2 | `20261205120100_release_lp_audience_levels_departments` | Target Audience required before publishing (programs created from 18 Nov); admin-only change to an approved compliance audience |
| 3 | `20261205120200_release_lp_review_publish_workflow` | Submit for Review, approver-only publishing, drafts locked while in review |

Each one copies its function and policy bodies verbatim from the original migration and changes
only the preview gate. Each rollback re-runs the original gated migration; neither direction
touches data.
