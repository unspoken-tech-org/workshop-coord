# Git, PR, and Deploy Policy

Applies to all four repositories. §1–§4 apply to `workshop_rest_api` and `flutter-workshop-front`; §5 covers specifics for `workshop-e2e-stack` and `workshop-infra`. The `plane-close-on-merge.yml` workflow is present in all four repos and only acts on PRs targeting `feature/**`.

## 1. Branches and PRs

| Scenario | Branch | PR / Merge | Who merges |
| :--- | :--- | :--- | :--- |
| **Module (default)** | `feature/<module-slug>` (from `main`) | 1 final PR into `main` (`--merge`) after QA validation | **Human** |
| **Module Work Item** | `<type>/WORKS-<id>-<slug>` (from `feature/<module-slug>`) | Sub-PR into `feature/<module-slug>` (green CI) | **Agent** |
| **Standalone Work Item / Expand-Contract** | `<type>/WORKS-<id>-<slug>` (from `main`) | Direct PR into `main` (`--merge`) | **Human** |
| **Hotfix with dirty `main`** | `fix/WORKS-<id>-<slug>` (from `release/X.Y`) | PR into `release/X.Y` → patch tag → PR back into `main` | **Human** |

### Permissions and PR Conventions
- **PR title & Agent Metadata:** use `<type>(WORKS-<id>): <short description>` (e.g., `feat(WORKS-12): add status filter`) and keep the `## Agent Metadata` block (`Agent: <harness>:<model>`, `Summary: <1-line>`) from `.github/pull_request_template.md`. When a sub-PR merges into `feature/**`, `plane-close-on-merge.yml` applies the `<harness>:<model>` label, logs the summary, and moves any `WORKS-<id>` found in the title/branch to `Done` (requires `PLANE_API_KEY` secret).
- **No remote CI polling:** after local checks pass (`scripts/check-local.sh`), push, open the PR, and report `checks pending` — never run `gh pr checks --watch` or `sleep` loops waiting for GitHub Actions.
- **E2E impact (`## E2E impactado`, required in front/API PRs):** section in the PR body listing impacted Patrol E2E groups (changed/removed `Semantics` identifiers, routes, labels, or endpoints found via `bash flutter-workshop-front/scripts/patrol/impacted.sh --base origin/<base>`), or `nenhum`. If a breakage is accidental (e.g., `Semantics(identifier:)` renamed/removed without a PRD decision), restore it in the same PR; if a `Semantics(identifier:)` is missing in the frontend, add it in code rather than using coordinates/labels in E2E. At the start of the Module's E2E Task, `scripts/patrol/impacted.sh` runs once against the accumulated diff (`origin/main..origin/feature/<module-slug>`) (see [PLANE_WORKFLOW.md](./PLANE_WORKFLOW.md)).
- **Allowed for agents:** open PRs, run CI, and **merge sub-PRs not targeting `main` or `release/*`** (with green CI), only after the Work Item closure comment/metadata is recorded in Plane. Sub-PRs for `human-gate` items are merged by the user.
- **Forbidden without explicit request:** direct push to `main` or `release/*`, squash/rebase on a shared branch, merging PRs into `main` or `release/*`, creating/moving/deleting `v*` tags, triggering **PRD** deploys or `terraform plan`/`apply`, or relaxing GitHub Environments / ref guards.

## 2. Parallel Modules

- Each Module lives on its own `feature/<module-slug>` cut from `main`.
- When a Module merges into `main`, other active `feature/*` branches sync via `git merge origin/main` (**never** `rebase` a shared branch).
- **Flyway:** if a migration version collides (e.g., `V23`), the second Module entering `main` renumbers when syncing. Within the **same wave** of a Module, serialize migration tasks or assign the exact `V<nn>` number in each brief to avoid collisions across parallel sub-PRs.
- **Single QA environment:** validate only one Module in QA at a time; warn before overwriting an in-use QA environment.
- **Cross-Module dependency:** record `Blocked by` in Plane and wait for the prerequisite Module to land on `main`.

## 3. Deploy Flow (QA and PRD)

1. **Sub-PRs (`feature/<module-slug>`):** automated CI only (`ci.yml`). No QA deploys per sub-PR.
2. **Final validation (once per Module):**
   - **Sync with `main`:** before the E2E Task and QA smoke, sync `feature/<module-slug>` with `origin/main` (`git merge origin/main`) across the Module's repos to resolve conflicts or Flyway collisions before final validation.
   - **Frontend dead-code check (when Frontend is in the Module):** run `bash flutter-workshop-front/scripts/check-dead-code.sh` on `feature/<module-slug>` before opening the final PR to `main` (clean unused files, test-only dead widgets, and dead members in a sub-PR if any are reported).
   - **Prerequisite:** Module E2E task completed (full E2E matrix green against `feature/<module-slug>`).
   - **QA deploy smoke:** `workflow_dispatch` on `deploy-api-qa.yml` pointing to `feature/<module-slug>` (no `-rc` tag). Verify: green run, Flyway validate OK, API healthy. QA uses a synthetic dataset (never restores PRD), so it validates the deployable artifact (image, secrets, gateway, migrations), not product UX.
   - **Human Gate:** manual validation of PRD acceptance criteria in the **local** environment (PRD-like, same stack used by E2E), running the Frontend from `feature/<module-slug>`.
   - **Migrations:** never edit a migration already applied in QA; create a new one. If it happens, align the QA database (schema + `flyway_schema_history` checksum) before deploying.
3. **Merge into `main` (Human):**
   - **API merges first** (keeping an additive contract compatible with the Frontend 1 version behind).
   - **Frontend merges second.**
   - **`workshop-e2e-stack` and `workshop-coord` merge last** (right after Frontend, so new flows and docs/skills never get ahead of an older Frontend on `main`).
4. **Production (Human):**
   - **API:** tag `vX.Y.Z` on `main` → `deploy-api-prod.yml` (requires: tag on `main`/`release/*`, green `ci.yml`, `production` Environment approval, and `allow_migrations=true` if Flyway migrations are present).
   - **Frontend:** tag `vX.Y.Z` on `main` (with API already in PRD) → publishes `/releases/latest`.
5. **Plane closure:** Module Work Items auto-close when sub-PRs merge; mark the **Module** as `Done`, check pending `human-gate` items, and record the release tag in a comment.

## 4. Release Safety Rules

- **Migrations in unreleased Modules:** while a Module has not yet shipped to PRD, schema adjustments should **edit the Module's existing migration** instead of stacking incremental migrations.
- **PRD migrations are forward-only:** once applied in production, never edit a published migration; always call out Flyway migrations explicitly in the PR and release notes.
- **QA ↔ PRD parity:** QA should mirror PRD (software versions, JVM/resource limits, networking); differences must be minimal and documented.
- **Expand/Contract:** when a Module requires an intermediate deploy, the *expand* Work Item ships as a standalone PR directly to `main`, deploys to PRD, and only then does the rest of the Module land.

## 5. Supporting Repositories (`workshop-e2e-stack` and `workshop-infra`)

### `workshop-e2e-stack` (Shared E2E Stack)

| Scenario | Branch | PR / Merge | Who merges |
| :--- | :--- | :--- | :--- |
| **Module Work Item** (stack/scenario updates) | `<type>/WORKS-<id>-<slug>` (from `feature/<module-slug>`) | Sub-PR into `feature/<module-slug>` (green checks) | **Agent** |
| Fix that must land on `main` without a Module | `fix/<slug>` (from `main`) | PR into `main` | **Human** |

- **Title:** `test(WORKS-<id>): <description>` (or `fix`/`chore`).
- **Never create tags:** this repo publishes no release artifact.
- **Impacted Patrol groups:** `bash flutter-workshop-front/scripts/patrol/impacted.sh --base origin/<base>` (no manual `grep`).
- Stack commands and scenarios: [workshop-e2e-stack/AGENTS.md](../workshop-e2e-stack/AGENTS.md) and `workshop-e2e-stack/docs/quickstart.md`.

### `workshop-infra` (IaC / Tailscale)

| Scenario | Branch | PR / Merge | Who merges |
| :--- | :--- | :--- | :--- |
| Tailnet policy change | `infra/<slug>` (from `main`) | 1 PR into `main` (`fmt`/`validate` in PR) | **Human** |
| Apply policy (`operation=apply`) | — | — | **Human** (dispatch with reviewed `plan_run_id`) |

- **Allowed for agents:** edit `tailscale/policy.hujson`, run `terraform fmt`/`validate`, open PR.
- **Forbidden for agents:** trigger `operation=plan`/`apply`, approve runs, edit policy via the Tailscale admin console.
- **Tailnet policy tests:** add one `tests` case in `policy.hujson` for every granted or denied access rule.
- Workflow details, R2 state, and credentials: [workshop-infra/AGENTS.md](../workshop-infra/AGENTS.md) and `workshop-infra/README.md`.

## 6. Main Checkout and Worktree Hygiene

- **Main checkouts always on clean `main`:** all 5 repositories under `<workspace-root>/` must stay on `main` synced with `origin/main`, with no in-progress edits. All branch work (`feature/*`, `feat/*`, `fix/*`, `docs/*`, `chore/*`) must happen in an isolated worktree (`isolation: "worktree"` in T3 Code or `git worktree add`).
- **Checkout-free auditing:** when inspecting a feature branch from the multi-repo root, always read `origin/<branch>` (never assume the main directory is checked out to that branch).
- **Diagnostics and safe cleanup:** run `bash workshop-coord/scripts/check-workspace.sh` to verify the state of all 5 main checkouts and skill symlinks, or `bash workshop-coord/scripts/check-workspace.sh --clean` to remove clean/pushed worktrees, prune stale local branches, and fast-forward `main`. To only bring the `main` checkouts up to date (nothing deleted), run `bash workshop-coord/scripts/check-workspace.sh --sync`.
