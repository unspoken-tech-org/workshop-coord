# Plane Operational Workflow (`WORKS`)

Plane project: **`WorkshopEletroluk` (`WORKS`)** — static `project_id`: `55acb764-0202-4375-b7bd-6a3de111a42b`. Always pass this `project_id` (and session-cached `state_id`s when known) in Plane subagent briefs to skip repeated project lookups. Because multiple orchestrator threads may run in parallel, keep `module_id`, `page_id`, and `WORKS-<id>` strictly scoped per thread/task.

## 1. Where Each Artifact Lives

| Layer | Location |
| :--- | :--- |
| **Living docs / PRDs** | Plane → **Pages** |
| **Delivery grouping** | Plane → **Modules** |
| **Executable tasks** | Plane → **Work Items** |
| **Dependencies / Parallelism** | Plane → **Relations** (`Blocked by` / `Blocking`) |
| **Future ideas** | Plane → **Intake** |
| **Investigations / Spikes** | Plane → **Work Item** with label `spike` |
| **Bugs** | Plane → **Work Item** with label `bug` (Standalone for prod/`main`, inside the Module for in-progress bugs, or **Intake** before triage) |
| **Codebase rules** | Git (`<repo>/AGENTS.md`, `CONVENTIONS.md`, ADRs) |

## 2. States, Labels, and Difficulty

- **States:** `Backlog` → `Todo` → `In Progress` → `Human Gate / Review` → `Done` (or `Cancelled`).
- **Labels:**
  - Repository: `backend`, `frontend`, `e2e`, `infra`
  - Control: `human-gate`, `spike`, `bug`
  - Agent (`<harness>:<model>`): `pi:deepseek-v4.1`, `claude-code:opus-5.5`, `antigravity:gemini-4-neon` (identifies the primary agent that executed the Work Item)
- **Priority (Bug severity):** `Urgent` (production broken / hotfix candidate), `High` (core flow broken, no workaround), `Medium` (workaround exists), `Low` (cosmetic / minor edge case).
- **Estimate (Difficulty tiers):** `Easy`, `Medium`, `Hard` — provider/model mapping lives in [MODEL_ROUTING.md](./MODEL_ROUTING.md).

## 3. Four-Phase Lifecycle

> **Module vs. Standalone Work Item:** use a **Standalone Work Item** (direct PR into `main`, no PRD/Module, still keeping `Hard` review before `Human Gate`) for 1–2 isolated items in the same repository; use a **Module** (`feature/<module-slug>`) for 3+ items, multiple waves, or cross-repository coordination.

1. **PRD on a Page (`human-gate`):** draft the PRD following [PRD_TEMPLATE.md](./PRD_TEMPLATE.md) — including the **Baseline versions** line from `bash workshop-coord/scripts/prd-baseline.sh` — and present it to the user for review; **never publish the Page or create the Module in Plane before explicit user approval**. When updating an existing PRD Page, first sync the current Plane Page content to a local session file (avoiding overwriting concurrent edits), edit locally, and push a **single `update`** to Plane once approved. When introducing a new screen/modal or meaningful UI evolution in `flutter-workshop-front` (see criteria in `PRD_TEMPLATE.md` §3), follow [MOCKUP_GUIDE.md](./MOCKUP_GUIDE.md) and [templates/ws-mockup-kit.html](./templates/ws-mockup-kit.html) against the **current base branch** (`origin/feature/<module-slug>` if it exists, otherwise `origin/main`) — capturing a real baseline PNG via `flutter test` (`test/support/baseline_capture.dart`) first when applicable — to present an **interactive mockup (`html_render`, Desktop + Mobile, with `Current ↔ Proposed` toggle for evolutions)** validated via `html_preview` and flagging any new design-system component before splitting into Work Items. Only after approval, create the Page and corresponding Module in Plane.
2. **Work Item breakdown:** revalidate the PRD against `main` (re-run `prd-baseline.sh`; if API/Front moved since the PRD's baseline, review the diff for conflicts with the PRD and update the line), create Work Items with repo label, Estimate, verifiable *Done when* criteria, and `Blocked by` relations.
   - **Module E2E Task:** create a companion Work Item `Update E2E flows — <module>` (label `e2e`) listing the **new Patrol E2E tests** required by the PRD acceptance criteria. It runs at the end of the Module after syncing `feature/<module-slug>` with `origin/main` (`git merge origin/main`): runs `bash flutter-workshop-front/scripts/patrol/impacted.sh --base origin/main` once against the accumulated diff to catch existing tests impacted by intentional contract changes, implements/updates tests in `flutter-workshop-front/patrol_test/` (and scenarios in `workshop-e2e-stack/db/scenarios/` when needed), and closes with the full Patrol Linux suite green against `feature/<module-slug>`. **Blocks the Module PR into `main`.**
   - **Exception:** if a breakage affects an active Patrol test or shared stack script blocking other work in progress, fix it immediately in a dedicated PR.
3. **Orchestration:**
   - **Opening a Module (before Wave 1):** the Orchestrator creates and pushes `feature/<module-slug>` from `origin/main` in each repository touched by the Module.
   - Have a Plane subagent ([MODEL_ROUTING.md](./MODEL_ROUTING.md)) list the Module items in `Todo` whose `Blocked by` items are `Done`.
   - Delegate independent items in parallel (in separate worktrees/sub-branches), choosing provider/model per [MODEL_ROUTING.md](./MODEL_ROUTING.md). Avoid parallel edits to shared files (router, DI, `ws_theme.dart`) and **Flyway collisions within the same wave** (serialize migration tasks or assign the exact `V<nn>` in each brief). For new API ↔ Front contracts, prefer **Wave 1 (API) → Wave 2 (Front)**; if run in parallel, pin the exact request/response JSON and error codes in PRD §2.
   - **Worktree hygiene:** remove each worktree as soon as its sub-branch is committed and pushed to prevent stacked worktrees.
   - **Wave review (`Hard`) + visual check:** once a wave's sub-PRs finish with green CI, delegate 1 `Hard` reviewer for the batch (`Easy`, `Medium`, and `Hard`) in a temporary integrated worktree based on `origin/feature/<module-slug>` (see [DELEGATION_BRIEF.md](./DELEGATION_BRIEF.md) §3). For waves with visual changes in `flutter-workshop-front`, the Orchestrator (or a temporary uncommitted test in the disposable worktree) captures and presents **screenshots of the changed screens** (Desktop/Mobile) to the user before merging into `feature/<module-slug>` (catching layout drift before QA smoke). Only PRs with findings go back for fixes; approved PRs proceed to closure and merge into `feature/<module-slug>`.
   - **Orchestrator-controlled Plane writes:** only the Orchestrator Agent decides state changes, PR links, comments, and Work Item creation/edits, and a Plane subagent ([MODEL_ROUTING.md](./MODEL_ROUTING.md)) applies them. Wherever this guide says the Orchestrator updates Plane, it means this. **Exception:** CI workflow `plane-close-on-merge.yml` moves Work Items to `Done` (and comments) when sub-PRs merge into `feature/**`; items with label `human-gate` or in `Human Gate / Review` receive a comment only. Subagents executing or reviewing Work Items never touch Plane: they cover only the technical scope and report back to the Orchestrator: PR/branch link, test/CI status, Flyway migration indicator, and any deviations or `human-gate` flags.
   - Pass to subagents only: the Work Item, target repository, and relevant PRD excerpt.
   - Move items to `In Progress` when starting. On any divergence or `human-gate`, stop, comment on the item, and notify the user.
   - **Mid-Module contract/rule changes:** internal tasks (bugfixes/refactors that do not alter contracts) do not touch the PRD Page. If a new task or decision changes a **contract, business rule, or acceptance criterion**: (1) approve via `human-gate` and update the PRD Page before delegating; (2) sweep Module Work Items through a Plane subagent — `Backlog`/`Todo`: update description/*Done when*/`Blocked by` (or `Cancelled` if obsolete); `In Progress`: cancel the subagent and re-delegate with the updated brief (if in `Human Gate / Review`, request adjustments before merge); `Done`: **do not reopen** — create a new delta Work Item referencing the previous one and update `Blocked by`.
4. **Closure:** link the PR with `WORKS-<id>`, apply the `<harness>:<model>` label of the primary executing agent, post the standardized execution comment (and review comment if reviewed by another agent), verify *Done when*, and transition to `Human Gate / Review` (when applicable) and `Done`. Since merging a sub-PR into `feature/**` auto-moves the item to `Done` (`plane-close-on-merge.yml`, template in `templates/`), **mandatory pre-merge Orchestrator checklist**: never merge a sub-PR before posting the execution comment, applying `<harness>:<model>`, and verifying *Done when*. `human-gate` items are merged by the user and moved to `Done` manually after validation. For **standalone Work Items** (direct PR into `main`), because `plane-close-on-merge.yml` only acts on `feature/**`, the Orchestrator moves the item to `Done` manually after merge into `main`. At Module close (before local Human Gate), reconcile the PRD Page with decisions recorded in closed items (without creating an extra admin task).

## 4. Execution Comment Template

Upon completing execution or review of a Work Item, the Orchestrator posts:

```markdown
### Execution Log
- **Role:** Execution *(or Review / Spike)*
- **Harness:** `pi` *(or `claude-code`, `antigravity`)*
- **Model:** `deepseek v4.1 flash 1017` (`thinking: low`)
- **Branch / PR:** `<branch>` (#<number>)
- **Summary:** <concise summary of what was delivered or reviewed>
- **Judgment failures (review):** <failure → root cause> *(or `none`)*
- **Improvement suggestions (review):** <file: proposed text> *(or `none`)*
```

## 5. Bug Workflow & Minimum Template

- **Production / `main` bugs:** create as a **Standalone Work Item** (or triage from **Intake**) with label `bug`, repo label, and `Priority`. Branch `fix/WORKS-<id>-<slug>` → direct PR into `main` (or `release/X.Y` hotfix if `main` is dirty; see [GIT_AND_DEPLOY.md](./GIT_AND_DEPLOY.md) §1). If 3+ related or cross-repo bugs need coordinated stabilization, group them in a **Module** (a scope list suffices; no full PRD required).
- **In-Module bugs (wave / review / QA):** create as a **Work Item inside the Module** with label `bug`. Branch `fix/WORKS-<id>-<slug>` → sub-PR into `feature/<module-slug>`. Do not touch the PRD Page unless the fix alters a contract or business rule.
- **Minimum bug description:**
  - **Origin / Environment:** production (`vX.Y.Z`) or Module (`feature/<slug>`)
  - **Actual vs. Expected:** observed behavior vs. expected behavior
  - **Reproduction:** steps, screen/endpoint, payload, or error log
  - **Done when:** verifiable criteria + regression test (unit/widget/API, or E2E when applicable)
