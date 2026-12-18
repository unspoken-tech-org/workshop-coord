# AGENTS.md — Coordination Hub (`workshop-coord`)

Entry point for orchestrator agents and multi-repo sessions in `workshop-fe-be`.

## Repository Map

| Repository | Scope | Plane Label |
| :--- | :--- | :--- |
| `workshop_rest_api` | Backend (Spring Boot / Java / Flyway) | `backend` |
| `flutter-workshop-front` | Frontend (Flutter Desktop / Mobile / Web) | `frontend` |
| `workshop-e2e-stack` | E2E tests (Maestro + Flutter Web) | `e2e` |
| `workshop-infra` | Infrastructure / Terraform | `infra` |
| `workshop-coord` | Coordination, Plane workflow, Git/Deploy policy | — |

## Essential Commands

- Validate all `AGENTS.md` budgets, links, and `CLAUDE.md` pointers: `bash workshop-coord/scripts/check-agents.sh`
- Check main checkouts, worktrees, and skill symlinks (`--clean` prunes safe ones): `bash workshop-coord/scripts/check-workspace.sh`
- Fast-forward clean `main` checkouts to `origin/main` (deletes nothing; silent when up to date): `bash workshop-coord/scripts/check-workspace.sh --sync`
- Print the PRD "Baseline versions" line (API/Front tag, commits ahead, and `origin/main` HEAD SHA): `bash workshop-coord/scripts/prd-baseline.sh`
- Lean Plane CLI (routine reads, state transitions, labels, comments without subagents): `bash workshop-coord/scripts/plane.sh <item|list-module|list-ready|start|set-state|add-label|comment>`

## Golden Rules

1. **Current code on `main` always wins** over any outdated doc, Page, or Work Item. Revalidate before implementing. The local `main` falls behind (merges happen on GitHub): run `bash workshop-coord/scripts/check-workspace.sh --sync` at session start and before drafting a PRD, splitting Work Items, or writing a brief. For any repo it reports `NOT SYNCED`, read `origin/main` (`git show origin/main:<path>`), never the working tree.
2. **Context economy:** read only the current task scope. When delegating to subagents, pass only the Work Item, target repo, and relevant PRD excerpt.
3. **Human gates (`human-gate`):** never proceed without explicit user confirmation on publishing PRDs in Plane, QA sign-offs, merges to `main`/`release/*`, `v*` tags, PRD deploys, or product/visual decisions.
4. **Plane is the single source of truth:** keep `In Progress`, `Human Gate / Review`, `Done`, and decision comments updated (CI auto-closes sub-PRs and applies `<harness>:<model>` labels on merge into `feature/**`). If a task has no Work Item, ask before creating one. **Never call Plane MCP directly:** use `scripts/plane.sh` for routine reads/updates, and delegate long PRD Pages or bulk creation to a `haiku`/`pi` subagent ([MODEL_ROUTING.md](./MODEL_ROUTING.md)).
5. **Prefer code over prose (Code-First Filter):** before adding or changing any command or guideline in any `AGENTS.md`, first evaluate whether it can be enforced deterministically (wrapper script, ArchUnit/`architecture_test`, linter, CI check, or PR template) and implement that instead; add prose to `AGENTS.md` only when automation cannot check it ([AGENTS_GUIDE.md](./AGENTS_GUIDE.md)).
6. **Agent hygiene & secrets:** never commit or log secrets/`.env`, never add README/docs unless requested, never touch unrelated files, and always list commands run and files changed in your summary.

## Read On Demand

Load only the guide needed for the **current phase** (do not preload delegation/git guides during Phase 1 discovery/PRD):

| Before you... | Read |
| :--- | :--- |
| create/refine PRDs, split Modules, or manage Plane (`WORKS`) | [PLANE_WORKFLOW.md](./PLANE_WORKFLOW.md) |
| pick provider/model for a subagent by Estimate *(after PRD approval)* | [MODEL_ROUTING.md](./MODEL_ROUTING.md) |
| write a subagent delegation brief *(after PRD approval)* | [DELEGATION_BRIEF.md](./DELEGATION_BRIEF.md) & [briefs/](./briefs/) |
| create branches, open/merge PRs, or run QA/PRD deploys *(after PRD approval)* | [GIT_AND_DEPLOY.md](./GIT_AND_DEPLOY.md) |
| draft a new PRD (`workshop-coord/prds/<slug>/PRD.md` + Plane Page) | [PRD_TEMPLATE.md](./PRD_TEMPLATE.md) |
| record or supersede a durable architectural decision (ADR) | [ADR_GUIDE.md](./ADR_GUIDE.md) |
| build a Phase 1 UI HTML mockup (`flutter-workshop-front`) | [MOCKUP_GUIDE.md](./MOCKUP_GUIDE.md) & [templates/ws-mockup-kit.html](./templates/ws-mockup-kit.html) |
| verify real app behavior (launch, doctor, drive, evidence, cleanup) | [skills/verify-workshop/SKILL.md](./skills/verify-workshop/SKILL.md) |
| create or refactor an `AGENTS.md` | [AGENTS_GUIDE.md](./AGENTS_GUIDE.md) |
| update replicated repo files (e.g., `plane-close-on-merge.yml`) | [templates/](./templates/) |
