# LEAP Insights

The internal Learning & Development operations platform for **Dermorepubliq Corporation**.

LEAP Insights is the system of record for learning design, training delivery, quality assurance, compliance and people development. It is used daily by the L&D team.

## Live and Preview

| | URL | Served from |
| --- | --- | --- |
| Live | https://dermorepubliqlnd.github.io/leap_insights/ | `index.html` |
| Preview | https://dermorepubliqlnd.github.io/leap_insights/preview/ | `preview/index.html` |

Both run against the same Supabase database.

## Technology

A single-file vanilla JavaScript application — no build step, no framework, no package manager — backed by Supabase (PostgreSQL with row-level security), hosted on GitHub Pages.

To run it locally, open `index.html` in a browser.

## Working on this repository

**If you are an AI coding agent, read [`AGENTS.md`](AGENTS.md) first, in full.** It covers the rules that are not obvious from the code, including the approval gates on Live deployment and the fact that Live and Preview share one database.

| Document | Covers |
| --- | --- |
| [`AGENTS.md`](AGENTS.md) | Rules, context and conventions for coding agents |
| [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) | Stack, modules, data model, integrations |
| [`docs/DEPLOYMENT.md`](docs/DEPLOYMENT.md) | Branching, release and migration procedure |
| [`docs/CONVENTIONS.md`](docs/CONVENTIONS.md) | Code conventions and UI/UX standards |
| [`docs/STATUS.md`](docs/STATUS.md) | What is built, unreleased, approved and undecided |
| [`supabase/README.md`](supabase/README.md) | Supabase layout and migration rules |

## A note on this repository being public

This repository is public because GitHub Pages serves the application from it. It contains no credentials. The Supabase anon key in the frontend is public by design and is constrained by row-level security.

Internal material — detailed security findings, organizational structure and business decisions under discussion — is deliberately kept out of this repository.
