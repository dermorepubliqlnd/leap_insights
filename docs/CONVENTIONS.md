# Conventions — LEAP Insights

Read `AGENTS.md` first.

---

## 1. Code conventions

**Match the surrounding code.** This file has grown over many months in a consistent style; a change written in a different idiom is harder to review than one that is slightly less elegant but consistent.

- **Prefixes namespace everything.** `_td` training delivery, `_lp` learning programs, `_idqa`, `_cqa`, `_sme`, `_sc` scorecard, `_kpi`, `_ckl` checklists. Use the right prefix for new functions.
- **Rendering** is template literals assigned to `innerHTML`, wired to global handlers. Do not introduce a virtual DOM, a template engine or a component abstraction.
- **Escape user content** with `Utils.esc()` wherever it reaches `innerHTML`.
- **Reads are synchronous** against the cache. **Writes are async**, Supabase first, cache second. Do not invert this.
- **One source of truth per rule.** If a business rule is already implemented in a function, call that function. Do not reimplement it locally, however small. Duplicate implementations drift silently — session closure had two, and the one that omitted a check was the one nobody noticed.
- **Comment the why.** The codebase documents decisions inline, with dates and the reason. Keep that up; it is the only record of intent in the file.
- **Dead code is removed, not commented out.** If it had no callers, delete it.

---

## 2. Editing a very large file safely

- Search for an anchor rather than relying on line numbers; they move.
- Make anchored, verified replacements. Confirm each one applied.
- After editing, verify: every inline script block passes `node --check`; `<div>` open and close counts are unchanged where they should be; no duplicate element ids; no reference remains to anything removed.
- When removing a feature, grep for **every** identifier it touched — functions, element ids, CSS classes, field names, and SQL function bodies — not just the obvious ones.

---

## 3. UI/UX standards

The owner maintains a formal UI/UX standard. What follows is the part that binds code. Where this summary and the owner's standard disagree, hers wins — ask.

### Action hierarchy

- **Global top bar:** Use Soft Navy (`#203B60`), light breadcrumbs and controls, and a white search field with dark text. Keep breadcrumbs, search and the Knowledge Base shortcut visible when scrolling. Breadcrumbs follow the current module and record. Global search keeps Ctrl + K. Use an icon-only circled question mark with a Knowledge Base tooltip and accessible name. The shortcut opens contextual help when available and otherwise opens the Knowledge Base home.
- **Workspace header:** Use the module icon, title, short description and the primary actions for the current view or record. Keep filters, tabs, cards, tables, forms and workflow steps in the workspace content.
- **Sidebar footer:** Keep the profile, account controls and sign-out at the bottom of the navigation.
- Every page answers: where am I, what matters here, what do I do next.
- **One prominent primary action**, chosen by role and record state.
- Secondary actions only where they support the current step.
- **Administrative and rare actions go in a three-dot menu** — edit details, close early, archive, delete, reopen, corrections. Never permanent header buttons.
- Hide actions that do not apply to the current role or state. Ordinary users never see admin controls.
- Never let an admin action outrank the user's own task.

### Visual language

- **Buttons are rectangular**, roughly 6px corners. Never pills.
- **No emojis anywhere in the interface.** Line SVG icons, `currentColor`, ~1.8 stroke, the same icon for the same meaning throughout.
- **Icon carries identity, colour carries state.** On a progress stepper the icon says which step; the colour says whether it is done, current, upcoming or blocked.
- **Kirkpatrick levels use their own tones** (v5.21, per the owner): L1 green, L2 blue, L3 purple, L4 yellow, taken from the existing `--green` / `--sky` / `--purple` / `--amber` token pairs. These overlap the status palette by hue, so a level badge always carries its text label (`L2 · Learning`) and never shares a cell with a status tag.
- **Six-tone status palette:** green done, amber waiting, red blocked, blue in progress, purple specialized, gray not started. Small rounded rectangles, light tint, darker text. No saturated fills, no pills.
- **Colour is never the only indicator.** Pair it with an icon or a word.
- **Use the existing CSS custom properties** (`--pri`, `--border`, `--text3`, `--blue-lt`, and the rest). Do not introduce parallel colour or spacing values; measure the tokens that exist rather than inventing new ones.
- **Color hierarchy (Sandra, 24 Dec 2026), every page:** navy navigation, blue-gray title header (`--head`), white workspace (`--bg`), white cards with a thin `--border` and light shadow, pastel only on section headers and small icon tiles, strong color only for statuses and actions. Summary tiles are white with a colored icon tile, never a pastel fill. Use `--inset` for hover and small recessed areas, not `--bg`; `--border-lt` is only for divider lines inside a card. Muted text is `--text3`; do not hard-code a lighter gray for text, except on dark surfaces.
- **Status text contrast (Sandra, 24 Dec 2026):** at least 4.5:1. Use the `--green`, `--amber`, `--orange`, `--sky`, `--teal` tokens for text; #b91c1c for red on light red. On a solid amber fill use dark text (#1f1300), not white. The brighter tones are for chart marks, dots and plain bars only.
- **8-point spacing:** 8 within a group, 16 within a component, 24 between sections, 32 between major regions.

### Forms and data

- **Dates display as `MMM DD, YYYY`, store as `YYYY-MM-DD`.** Deadlines are end of day, Asia/Manila, implied rather than printed.
- Keep the calendar picker icon at the far right of the date field, centered vertically beside the date in both focus states.
- **Searchable dropdowns**, not native selects, for lists over about seven options or any list of people or records. Store the ID, never the display text.
- Required markers visible, validation specific and placed above the action.
- Placeholders show examples, not instructions.
- Page actions (Sandra, 24 Dec 2026): on a page where work is saved or moved forward, the actions sit in one bar that stays in view (`td-finish is-bar`), in a fixed order with the next step last. It is at the bottom on Delivery, where completing comes last, and at the top on the Training Report, where sending it must be seen first. They do not move when the page changes between view, edit and later states. Actions for one section stay in that section's header.
- Table alignment (Sandra, 24 Dec 2026): short columns (row number, ID, attendance, scores, status, date, tick boxes) are centered; names, departments and longer text are left. A heading always matches its column. Digits must still line up: give score boxes one width, or center the scores as a right-aligned block. Tabular figures where numbers are compared.

### View and edit modes

- **Same layout, same components, different interaction states.** For the same record or workflow step, reuse the card structure, column proportions, responsive breakpoints, icons, field labels and order, grouping, and design tokens across modes. Keep workflow navigation and contextual help in the same places.
- View mode presents saved values, links, statuses, and explicit empty states as readable content. Show editing actions when the user's permissions and the record state allow them.
- Edit mode puts inputs in the same field positions and shows required markers, validation, conditional fields, and the appropriate save and cancel actions.
- Reuse the existing rendering helpers and styles for both modes. Apply the standard as each module is created or refined.

### Behavioural principles

These matter as much as the visual rules:

- **Never re-ask for what the application already holds or can derive.** Creation dates, actors, timestamps, durations from the program, on-time calculations — all automatic. Every field removed is governance that stops feeling like paperwork.
- **Show blockers before the action, not after.** List unmet requirements on the record, each linking to where it is resolved. Explain the dependency in plain language. A disabled control always carries its reason.
- **Design for interruption.** Save Draft, an unsaved-changes warning, a visible last-saved time, persistent filters. Do **not** autosave records that others depend on.
- **Progress names the next step**, not a percentage. "4 of 5 requirements" plus the next action beats "80% complete".
- **Prioritize by permission and assignment, never by job title.**
- **Reserve confirmation for consequential actions** — publication, deletion, reopening, releasing results. Confirming routine saves trains people to click through the ones that matter.

---

## 4. Writing for the product owner

- Plain language, outcome first. She is not a developer.
- Lead with the result or the recommendation, then the detail.
- Flag conflicts with existing rules rather than silently resolving them.
- Say what you did not do, and why, rather than leaving it implied.
- Never claim something was verified unless it actually was.

---

## 5. Documentation upkeep

See `AGENTS.md` section 11. In short: update the relevant document in the same commit as the change, record decisions rather than intentions, link rather than duplicate, and delete what is no longer true.
