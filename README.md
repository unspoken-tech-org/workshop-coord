# Workshop Coordination Hub (`workshop-coord`)

Multi-repo engineering governance, release policy, and AI-assisted delivery workflow for the **Eletroluk Workshop Management System** — a production repair-shop platform operated daily by a 6-person team across backend, multi-platform frontend, end-to-end automation, and private infrastructure repositories.

> **Part of the Eletroluk Workshop platform:**
> - **Backend API (Java 25 / Spring Boot 3.5 / PostgreSQL 16):** [`workshop_rest_api`](https://github.com/unspoken-tech-org/workshop_rest_api)
> - **Frontend App (Flutter Desktop / Web / Mobile):** [`flutter-workshop-front`](https://github.com/unspoken-tech-org/flutter-workshop-front)
> - **E2E Automation Harness (Maestro + isolated tmpfs stack):** [`workshop-e2e-stack`](https://github.com/unspoken-tech-org/workshop-e2e-stack)
> - **Infrastructure (Terraform / Tailscale ACLs):** `workshop-infra` *(private)*

---

## Why This Repository Exists

Operating multiple repositories with AI coding agents requires the same engineering discipline as operating them with a human team — plus explicit guardrails where LLMs tend to drift.

This repository serves as the **single source of truth** for cross-repo rules, human approval gates, spec-driven delivery, and automated governance checks. Architecture decisions, product trade-offs, visual sign-offs, and production releases remain strictly **human-owned**; agents execute bounded Work Items under verifiable contracts, automated tests, and mandatory wave code reviews.

---

## Core Engineering Practices

- **Spec-Driven Delivery & Human Gates ([`PLANE_WORKFLOW.md`](./PLANE_WORKFLOW.md), [`PRD_TEMPLATE.md`](./PRD_TEMPLATE.md)):**
  - Every multi-item initiative starts with a PRD draft and, for UI changes, an interactive HTML mockup built against a real Flutter baseline PNG ([`MOCKUP_GUIDE.md`](./MOCKUP_GUIDE.md)) before any code is written.
  - Explicit `human-gate` checkpoints block publishing PRDs, merging into `main`/`release/*`, cutting `v*` release tags, running Terraform `plan`/`apply`, or deploying to production.
- **Release Safety & Backward-Compatible Contracts ([`GIT_AND_DEPLOY.md`](./GIT_AND_DEPLOY.md)):**
  - Feature Modules integrate on `feature/<module-slug>` via sub-PRs, pass a full E2E matrix and QA deploy smoke test, and merge into `main` in strict order: **API → Frontend → E2E & Coord**.
  - APIs evolve additively (1-version-behind frontend compatibility) with explicit *expand/contract* plans and forward-only Flyway migrations in production.
- **Structured Agent Delegation & Wave Code Reviews ([`DELEGATION_BRIEF.md`](./DELEGATION_BRIEF.md), [`MODEL_ROUTING.md`](./MODEL_ROUTING.md)):**
  - 8 judgment axioms distilled from real production/PR regressions (async state settling, user draft preservation, content-based keys, contract invariants, test-backed fixes).
  - Task complexity routing (`Easy` / `Medium` / `Hard`) paired with a mandatory `Hard`-tier wave review on an integrated temporary worktree before merging into `feature/<module-slug>`.
- **Prefer Code Over Prose ([`scripts/`](./scripts/)):**
  - [`scripts/check-agents.sh`](./scripts/check-agents.sh) enforces `AGENTS.md` size budgets (≤85 lines / ≤5,000 bytes), required sections, `CLAUDE.md` pointers, relative doc links across all 5 repos, and single-source commit rules.
  - [`scripts/check-mockup-tokens.sh`](./scripts/check-mockup-tokens.sh) verifies that CSS tokens in [`templates/ws-mockup-kit.html`](./templates/ws-mockup-kit.html) stay 1:1 in sync with `WsColors` and `WsRadius` in `flutter-workshop-front`.
  - [`scripts/check-workspace.sh`](./scripts/check-workspace.sh) audits main checkouts, worktrees, and skill symlinks across the 5 repositories (`--clean` safely prunes pushed worktrees and stale local branches).
- **Real End-to-End Verification ([`skills/verify-workshop/SKILL.md`](./skills/verify-workshop/SKILL.md)):**
  - Standardizes how agents boot, health-check (`doctor.sh`), drive, triage, and tear down the isolated full-stack E2E harness (`Flutter Web → Fault Proxy → Spring Boot → tmpfs PostgreSQL`) without touching QA or production databases.

---

## Repository Layout

| Path | Purpose |
| :--- | :--- |
| [`AGENTS.md`](./AGENTS.md) | Entry point for orchestrator agents and multi-repo sessions |
| [`AGENTS_GUIDE.md`](./AGENTS_GUIDE.md) | Authoring rules and size budgets for `AGENTS.md` across repos |
| [`PLANE_WORKFLOW.md`](./PLANE_WORKFLOW.md) | 4-phase delivery lifecycle, Plane states/labels, and wave orchestration |
| [`GIT_AND_DEPLOY.md`](./GIT_AND_DEPLOY.md) | Branching, sub-PRs, QA smoke, production tags, and Flyway release safety |
| [`DELEGATION_BRIEF.md`](./DELEGATION_BRIEF.md) | 8 judgment axioms, brief assembly, and wave code review protocol |
| [`MODEL_ROUTING.md`](./MODEL_ROUTING.md) | Model and effort routing by Work Item difficulty (`Easy` / `Medium` / `Hard`) |
| [`PRD_TEMPLATE.md`](./PRD_TEMPLATE.md) | Standard PRD structure (contracts, visual delta, acceptance criteria) |
| [`MOCKUP_GUIDE.md`](./MOCKUP_GUIDE.md) | Interactive HTML mockup workflow using real Flutter baseline PNGs |
| [`briefs/`](./briefs/) | Reusable delegation brief templates (`back`, `front`, `e2e`) |
| [`skills/verify-workshop/SKILL.md`](./skills/verify-workshop/SKILL.md) | Full-stack verification skill wired to `workshop-e2e-stack` |
| [`templates/`](./templates/) | Single-source commit guide, `plane-close-on-merge.yml` CI workflow, and HTML mockup kit |
| [`scripts/`](./scripts/) | Automated governance checks (`check-agents.sh`, `check-mockup-tokens.sh`, `check-workspace.sh`) |

---

## Running Governance Checks

From the multi-repo workspace root (where sibling repositories are checked out side by side):

```bash
bash workshop-coord/scripts/check-agents.sh
bash workshop-coord/scripts/check-workspace.sh
```

This validates `AGENTS.md` budgets, required sections, `CLAUDE.md` pointers, cross-repo markdown links, single-source `commits.md`, and design-token parity with `flutter-workshop-front`.
