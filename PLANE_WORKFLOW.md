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

1. **Phase 0 + PRD on a Page (`human-gate`):** before drafting the PRD or generating HTML mockups, run **1 single round of closed questions** with the user to lock down Execution Mode (`Module` vs. `Standalone`), Target Platforms (`API only`, `Desktop`, `Mobile`, `Desktop + Mobile`), Autonomy/Gates, and any open product/UX decisions. Then draft the PRD following [PRD_TEMPLATE.md](./PRD_TEMPLATE.md) — including the **Baseline versions** line from `bash workshop-coord/scripts/prd-baseline.sh` — and present it to the user for review; **never publish the Page or create the Module in Plane before explicit user approval**. Encourage **batch feedback** (all numbered PRD/mockup adjustments in one reply with `[Desktop]`/`[Mobile]`/`[Both]` tags) to avoid repeated render cycles. When updating an existing PRD Page, first sync the current Plane Page content to a local session file (avoiding overwriting concurrent edits), edit locally, and push a **single `update`** to Plane once approved. When introducing a new screen/modal or meaningful UI evolution in `flutter-workshop-front` (see criteria in `PRD_TEMPLATE.md` §3), follow [MOCKUP_GUIDE.md](./MOCKUP_GUIDE.md) and [templates/ws-mockup-kit.html](./templates/ws-mockup-kit.html) against the **current base branch** (`origin/feature/<module-slug>` if it exists, otherwise `origin/main`) — capturing a real baseline PNG via `flutter test` (`test/support/baseline_capture.dart`) first when applicable — to present an **interactive mockup (`html_render`, Desktop + Mobile, with `Current ↔ Proposed` toggle for evolutions)** validated via `html_preview` and flagging any new design-system component before splitting into Work Items. Only after approval, create the Page and corresponding Module in Plane.
   - **Two-thread rule (recommended):** close **Thread 1 (Spec)** once the PRD Page, Module, and Work Items are created; start **Thread 2 (Delivery)** clean (0k tokens, no mockup PNGs in context) to run Phase 3–4.
2. **Work Item breakdown:** revalidate the PRD against `main` (re-run `prd-baseline.sh`; if API/Front moved since the PRD's baseline, review the diff for conflicts with the PRD and update the line), create Work Items with repo label, Estimate, verifiable *Done when* criteria, and `Blocked by` relations.
   - **Module E2E Task:** create a companion Work Item `Update E2E flows — <module>` (label `e2e`) listing the **new Patrol E2E tests** required by the PRD acceptance criteria. It runs at the end of the Module after syncing `feature/<module-slug>` with `origin/main` (`git merge origin/main`): runs `bash flutter-workshop-front/scripts/patrol/impacted.sh --base origin/main` once against the accumulated diff to catch existing tests impacted by intentional contract changes, implements/updates tests in `flutter-workshop-front/patrol_test/` (and scenarios in `workshop-e2e-stack/db/scenarios/` when needed), and closes with the full Patrol Linux suite green against `feature/<module-slug>`. **Blocks the Module PR into `main`.**
   - **Exception:** if a breakage affects an active Patrol test or shared stack script blocking other work in progress, fix it immediately in a dedicated PR.
3. **Orchestration:**
   - **Opening a Module (before Wave 1):** the Orchestrator creates and pushes `feature/<module-slug>` from `origin/main` in each repository touched by the Module.
   - List ready `Todo` items in the Module via `bash workshop-coord/scripts/plane.sh list-ready "<module>"` (or a Plane subagent when checking complex `Blocked by` graphs).
   - Delegate independent items in parallel using `delegate_task` with `isolation: "worktree"` (never manual worktrees), choosing provider/model per [MODEL_ROUTING.md](./MODEL_ROUTING.md). Avoid parallel edits to shared files (router, DI, `ws_theme.dart`) and **Flyway collisions within the same wave** (serialize migration tasks or assign the exact `V<nn>` in each brief). For new API ↔ Front contracts, prefer **Wave 1 (API) → Wave 2 (Front)**; if run in parallel, pin the exact request/response JSON and error codes in PRD §2.
   - **Worktree hygiene:** T3 Code manages `isolation: "worktree"` lifecycles; run `bash workshop-coord/scripts/check-workspace.sh --clean` periodically to prune merged/stale worktrees and keep main checkouts clean.
   - **Tiered wave review + visual check:** once a wave's sub-PRs finish with green CI, apply the review tier in [MODEL_ROUTING.md](./MODEL_ROUTING.md) (Tier 0 `Easy` → quick Orchestrator diff check + direct merge; Tier 1 `Medium` → `opus 5.5` `effort: low`; Tier 2 `Hard`/cross-PR → `opus 5.5` `effort: medium` in a temporary worktree built with `scripts/wave-integrate.sh`; see [DELEGATION_BRIEF.md](./DELEGATION_BRIEF.md) §3). For waves with visual changes in `flutter-workshop-front`, capture screenshots of the changed screens (Desktop/Mobile) and present them to the user before merging into `feature/<module-slug>` — in sessions >100k tokens (or always in Phase 3), delegate PNG inspection to a lightweight subagent returning text-only findings so the Orchestrator's prompt cache is preserved. Only PRs with structural findings go back for fixes (trivial `<20`-line findings are fixed directly by the Orchestrator); approved PRs merge into `feature/<module-slug>`.
   - **Wave checkpoint (`/compact`):** at the end of every wave, print a compact status block (closed PRs, next wave items, open blockers) and prompt the user to run `/compact` (or start a fresh thread) before launching the next wave.
   - **Orchestrator-controlled Plane writes:** only the Orchestrator Agent decides state changes, PR links, comments, and Work Item creation/edits — executed via `bash workshop-coord/scripts/plane.sh` for routine updates or a Plane subagent for long Pages/bulk creation ([MODEL_ROUTING.md](./MODEL_ROUTING.md)). **Exception:** CI workflow `plane-close-on-merge.yml` moves Work Items to `Done`, applies the `<harness>:<model>` label, and posts the execution summary automatically when sub-PRs merge into `feature/**` (reading `## Agent Metadata` from the PR body); items with label `human-gate` or in `Human Gate / Review` receive the label + comment only. Subagents executing or reviewing Work Items never touch Plane: they include `## Agent Metadata` in the PR body and report back to the Orchestrator.
   - Pass to subagents only: the Work Item, target repository, and relevant PRD excerpt.
   - Move items to `In Progress` when starting. On any divergence or `human-gate`, stop, comment on the item, and notify the user.
   - **Mid-Module contract/rule changes:** internal tasks (bugfixes/refactors that do not alter contracts) do not touch the PRD Page. If a new task or decision changes a **contract, business rule, or acceptance criterion**: (1) approve via `human-gate` and update the PRD Page before delegating; (2) sweep Module Work Items through a Plane subagent — `Backlog`/`Todo`: update description/*Done when*/`Blocked by` (or `Cancelled` if obsolete); `In Progress`: cancel the subagent and re-delegate with the updated brief (if in `Human Gate / Review`, request adjustments before merge); `Done`: **do not reopen** — create a new delta Work Item referencing the previous one and update `Blocked by`.
4. **Closure:** ensure the PR title carries `WORKS-<id>` and the PR body includes `## Agent Metadata` (`Agent: <harness>:<model>` and `Summary: <1-line>`). When the sub-PR merges into `feature/**`, `plane-close-on-merge.yml` automatically applies the `<harness>:<model>` label, posts the execution summary, and transitions the item to `Done` — no manual pre-merge Plane roundtrip is required unless recording non-trivial review findings (via `scripts/plane.sh comment`). `human-gate` items are merged by the user and moved to `Done` manually after validation. For **standalone Work Items** (direct PR into `main`), because `plane-close-on-merge.yml` only acts on `feature/**`, close via `scripts/plane.sh` after merge into `main`. At Module close (before local Human Gate), reconcile the PRD Page with decisions recorded in closed items (without creating an extra admin task).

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
