# Delegation Brief

For the **coordinator**. Subagents never read this file: they receive only the concrete brief assembled from it.

Layers: **axioms** (here) → **task-type template** ([briefs/](./briefs/)) → **concrete brief** (task-specific questions and acceptance test scenarios). Codebase facts live in each repo's `AGENTS.md`; procedures (branches, states, PRs) live in [GIT_AND_DEPLOY.md](./GIT_AND_DEPLOY.md) and [PLANE_WORKFLOW.md](./PLANE_WORKFLOW.md). Anything verifiable by a script does not belong here.

## 1. Judgment Axioms (max 8)

Each axiom cites the real incident that created it. New incidents become examples under an existing axiom; add a new axiom only if none cover it. When the list is full, merge or cut.

1. **Every async state settles.** Double triggers, screen closed mid-flight, stale response arriving late — loading always terminates and the result reflects the latest intent. *Ex.: PR front#93, `refresh()` during `reload()` left the loader stuck forever.*
2. **User data is never discarded by side effects.** Reloads, navigation, or errors must not wipe forms, drafts, or selections. *Ex.: PR front#93, refresh on back navigation overwrote device edits and secondary phone numbers.*
3. **Failures preserve the last valid state.** Transient errors must not clear already-loaded data. *Ex.: PR front#93, a re-read failure hid the READY modal template.*
4. **Identity is content-based.** Keys, comparisons, and caches must not depend on object identity. *Ex.: PR front#93, `ValueKey(phones.hashCode)`. PR front#182, a reused build copy kept old file times and old packages, so Patrol passed on stale native code and dependencies; a task that reuses a build needs a test that changes both, with old file dates.*
5. **External contracts are invariant unless explicitly changed.** API payload formats, routes, and E2E identifiers do not change unless declared in the brief; any declared change must be listed under `## E2E impactado`. *Ex.: PR front#94 removed `body.badge.*` identifiers used by flow f26.*
6. **Behavior only exists if a test proves it.** Every fix ships with a test that fails without it. Before deleting a test, name the exact test that still proves each live behavior — one case per line, never aggregated.
7. **Architecture and layout/UX decisions belong to the coordinator (approved by the user).** The brief delivers the decided design; the subagent executes it. If a meaningful visual gap is not covered by `CONVENTIONS.md` or the brief's reference, stop and flag `human-gate` instead of inventing.
8. **Removals and contract changes leave no dangling references.** When removing a symbol or changing operational stack flags/CLIs, update every entry-point doc citing them (`CONVENTIONS.md`, `AGENTS.md`, `SKILL.md`, `docs/quickstart.md`) in the same PR/Module.

## 2. Assembling a Brief

1. Pick the task-type template from [briefs/](./briefs/) (`front-tela-estado.md`, `back-endpoint-migration.md`, `e2e-flows.md`; if none fits, start from the axioms).
2. For each applicable axiom, write **concrete questions** referencing the task's files.
3. Write the **acceptance test scenarios** (name + expected behavior). Required: the subagent implements until they pass and may add more. When a fix depends on an API value (field name, enum, sort order), cite the backend source (`file:line` on `origin/main`) in the brief and require at least one test building its input through `fromJson` with a payload shaped like the real response.
4. Fill in scope (allowed/forbidden files — avoiding overlap on shared files within the same wave; if two parallel items must touch a shared widget/header, pin the shared interface contract in both briefs and require a narrow-viewport `360px` + high `textScaleFactor` test; when parallel Flyway migrations exist, pin the exact `V<nn>` number in each brief; when API and Front run in parallel, pin the exact request/response JSON and error codes), base/target branch, validation commands, and the template's report format. When the Module has `workshop-coord/prds/<module-slug>/PRD.md` (and optional `contract.md` / `mockup.html`), read them directly via `read_file` and pass only the relevant excerpt/path to the subagent (zero Plane MCP calls).
5. **Isolation & shell efficiency:** use `delegate_task` with `isolation: "worktree"` for code-editing subagents — never instruct subagents to create/remove manual worktrees under `/tmp/`. Run **focused** local checks (`./gradlew spotlessApply :apps:api:test --tests ...`, `flutter analyze`, `flutter test <changed_tests> test/architecture/architecture_test.dart`) in foreground (no background wrapper + `until grep` polling; leave full integration/full-suite runs to PR CI and Module end, and reserve background runs only for long E2E runs like `scripts/patrol/run.sh linux`). In Flutter repos, always run `flutter pub get` before `dart format --output=none --set-exit-if-changed` (without `.dart_tool/package_config.json`, `dart format` falls back to the wrong style and misses CI formatting). Subagents never wait on remote GitHub CI (`gh pr checks --watch`, `sleep` loops): after local tests pass, push, open the PR (including `## Agent Metadata` with `Agent: <harness>:<model>` and `Summary: <1-line>`), and return immediately with `checks pending`. When delegating to `pi` or `opencode`, include a brief note to batch read-only inspection commands (`git status`, `git log`, `ls`) into a single bash call rather than one command per turn.
6. **First step of every brief:** `git fetch && git merge origin/<base>`; resolve conflicts before editing code.
7. **Close every brief with verifiable lines:** for `flutter-workshop-front` (and API contract changes, run by the Orchestrator from the workspace root if the backend worktree has no sibling front checkout), run `bash flutter-workshop-front/scripts/patrol/impacted.sh --base origin/<base>` (no manual `grep` in `patrol_test/`); every subagent ends its report with `PR <URL>, head <SHA>, checks and reviews <state>, model <harness:model> effort <n>`.

## 3. Tiered Wave Code Review

Apply review rigor by risk ([MODEL_ROUTING.md](./MODEL_ROUTING.md)) once wave sub-PRs have green CI (before merging into `feature/<module-slug>` and before `Human Gate / Review`). If a wave exceeds 3–4 PRs or ~1,000 diff lines, split into 2 batches (e.g., per repository).

- **Tier 0 (`Easy`, `<150` diff lines, no auth/Flyway/contract/async-state):** green CI + ArchUnit/`architecture_test` + quick diff sanity check by the Orchestrator → merge directly without spawning an Opus reviewer.
- **Tier 1 (`Medium`):** `claude-code` / `opus 5.5` (`effort: low`) reviewing PR diffs against axioms, brief spec, and contracts; when only 1 PR is in the repo and CI is green, do not re-run full test suites.
- **Tier 2 (`Hard`, auth, concurrency, Flyway, or 2+ PRs interacting across a repo/contract):** `claude-code` / `opus 5.5` (`effort: medium`) in a temporary integrated worktree built with `bash workshop-coord/scripts/wave-integrate.sh up <repo> <base> <branch1> [branch2 ...]` (and cleaned up with `wave-integrate.sh down <repo> <wt_dir>`). Run build/tests once in the integrated worktree when 2+ sub-PRs share a repo. Merge conflicts during assembly are reported as a wave finding, never resolved by the reviewer. The reviewer **never** edits code to fix issues, never pushes, and never merges on GitHub.
- **Reviewer input:** list of `(WORKS-<id>, PR URL, original brief, scripts/patrol/impacted.sh output when applicable)` for each sub-PR in the wave (verify adherence to the axioms, the brief's spec/visual reference, and whether any accidental contract/`Semantics` breakage should be restored in the PR itself).
- **Wave visual check (Frontend):** when a wave includes visual changes in `flutter-workshop-front`, capture **real screenshots of the changed screens** (Desktop and Mobile, when applicable) via `./scripts/capture-screen.sh <scenario> --viewports desktop,mobile,360 --out <dir>` in a disposable worktree (see [MOCKUP_GUIDE.md](./MOCKUP_GUIDE.md) §1). In sessions >100k tokens (or always in Phase 3), delegate PNG visual auditing to a lightweight subagent returning **text-only** findings and present the PNG paths directly to the user so the Orchestrator's prompt cache stays intact.
- **Reviewer output:** findings grouped **by `WORKS-<id>` / PR** + a **Cross-PR / Wave Integration** section (inconsistencies across PRs in the batch, explicitly cross-checking API DTOs/errors ↔ Flutter models/parsers when both are in the wave) + the two sections below:

**Judgment failures** — evidence-only (concrete finding → model decision that caused it), classified by root cause:

| Cause | Where to fix |
| :--- | :--- |
| Incomplete brief (coordinator did not decompose the axiom) | task-type template or this file |
| Undocumented convention | repo `AGENTS.md` |
| Model limit (was in the brief and still failed) | [MODEL_ROUTING.md](./MODEL_ROUTING.md) |
| Machine-verifiable | script in `scripts/` |
| One-off | nothing |

**Improvement suggestions** — target file + proposed text, or `none`. Reviewers do not edit `workshop-coord`: the coordinator logs suggestions in each Work Item's review comment and proposes the change to the user when a cause repeats or is severe. Approved wave PRs merge into `feature/<module-slug>` (CI auto-closes in Plane via `## Agent Metadata`); trivial findings (`<20` lines) are fixed directly by the Orchestrator; structural findings return to the agent with the same brief + findings (**max 2 rounds** on `Easy`/`Medium` — if unresolved, escalate to `Hard`, or `human-gate` if requirements are ambiguous). Re-checks by the `Hard` reviewer run in a new session and validate **only the fixed PRs**, without re-reviewing the entire wave.
