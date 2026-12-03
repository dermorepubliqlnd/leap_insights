# Deployment and Migration Procedure — LEAP Insights

Read `AGENTS.md` first. **Nothing in this file may be carried out on Live without the owner's explicit approval for that specific change.**

---

## 1. Branching

There is one branch: **`main`**. GitHub Pages serves from it.

| Path on `main` | Serves |
| --- | --- |
| `index.html` | Live |
| `preview/index.html` | Preview |

Both channels therefore live on the same branch. A commit touching `preview/index.html` does not affect Live. A commit touching root `index.html` **is** a Live deployment, and requires approval.

Commits that touch only documentation, migrations or rollback scripts do not change either application, and are safe.

---

## 2. Release procedure

A release is a file copy. There is no build.

1. **Confirm approval.** Explicit, for this specific change. Not implied by an earlier approval of something else.
2. **Syntax-check the Preview file.** Extract each inline `<script>` block and run `node --check` on it. A syntax error in one block silently disables every later block.
3. **Back up the current Live file** before overwriting it, with the version and date in the filename.
4. **Copy `preview/index.html` to `index.html` at the root, unchanged.** Do not edit during the copy. If Live needs to differ from Preview, that difference belongs in Preview first.
5. **Commit** with a message naming the version and what changed.
6. **Wait for GitHub Pages to rebuild** — roughly 20 to 30 seconds.
7. **Verify Live yourself** with a cache-busting query string (for example `?v=1`). Confirm it loads, the console is clean, and the changed area behaves as expected.
8. **Ask users to hard-refresh** (Ctrl+Shift+R). The browser will otherwise serve the cached file.
9. **Record the release** in `docs/STATUS.md` and in the owner's revision log.

### If a release goes wrong

Restore the backed-up file to the root and commit. This is why step 3 is not optional.

---

## 3. Updating Preview

Same as above but writing to `preview/index.html`, and without the approval gate for the file itself. Preview is for validation, so put changes there freely — but remember the database is shared, so any **data** written during testing is real.

Use clearly named test records (`LEAP Test`, `TS-2026-0xx`) and delete them when finished. Note that there is currently **no interface for deleting a training session**; removing one requires a database operation, which needs approval.

---

## 4. Database migrations

Full rules: `supabase/README.md`. The essentials:

### Writing a migration

- One file per change: `supabase/migrations/<UTC timestamp>_<short_name>.sql`
- Wrap it in `begin;` / `commit;`
- Write a matching `supabase/rollback/<same timestamp>_<short_name>_ROLLBACK.sql`
- Start with a comment block explaining **why**, not just what
- Functions use `security definer set search_path = ''` and fully qualified names, matching the existing house style

### Applying it

1. **Order matters, and it depends on the direction of the change:**
   - **Adding** a column that new code writes → apply the migration **before** releasing the code
   - **Removing** a column that old code writes → release the code **first**, then drop the column
   
   Getting this backwards breaks Live. The field-map layer tolerates unknown columns on read, but a write to a dropped column fails.

2. **Preview-gating.** A rule that should apply to Preview only is written against `is_preview_request()`, and released later by a separate `_release` migration that removes the gate. Note that **triggers cannot be meaningfully gated** this way for security fixes — a gated security fix leaves Live exposed.

3. **Apply, then verify.** Confirm the object exists and behaves as intended. For anything touching permissions, test with a controlled transaction that rolls back, never by reading the policy text alone.

4. **Commit the migration file** so the repository matches what is deployed. A live change with no committed migration will confuse the next agent.

### Never

- Edit a migration that has been applied
- Re-run a historical migration — some copy or backfill data
- Drop a column without first grepping **every SQL function body** for it. PostgreSQL does not validate column references inside `plpgsql` at definition time, so the function stays valid and breaks at runtime. This has already happened once (2026-12-02, `can_manage_facilitation_rates`).

---

## 5. Commit access

The repository is **public**, and agents may not have push credentials. Where that is the case, commits are made through the GitHub web interface in the owner's signed-in browser: navigate to the upload URL for the target folder, attach the file, set the commit message, and commit.

**Never write a personal access token into a file, a command, or a commit.** If a token is ever pasted into a conversation, tell the owner to revoke it immediately.

---

## 6. Backups

Supabase is on the **free plan, which includes no automated backups.** A scheduled export to the owner's OneDrive is an approved recommendation but is not yet in place — see `docs/STATUS.md`.

Until it is, treat every destructive database operation as unrecoverable, and take a manual export first.

---

## 7. Release checklist

```
[ ] Owner's explicit approval for this specific change
[ ] Each inline <script> block passes node --check
[ ] Structural checks done (div balance, no duplicate ids, no orphan references)
[ ] Migration applied in the correct order relative to the code
[ ] Current Live file backed up with version and date
[ ] preview/index.html copied to root unchanged
[ ] Committed with a descriptive message
[ ] Live verified with a cache-busting query string, console clean
[ ] Users told to hard-refresh
[ ] docs/STATUS.md updated
[ ] Owner's revision log updated
```
