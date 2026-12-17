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
4. Fill in scope (allowed/forbidden files — avoiding overlap on shared files within the same wave; if two parallel items must touch a shared widget/header, pin the shared interface contract in both briefs and require a narrow-viewport `360px` + high `textScaleFactor` test; when parallel Flyway migrations exist, pin the exact `V<nn>` number in each brief; when API and Front run in parallel, pin the exact request/response JSON and error codes), base/target branch, validation commands, and the template's report format.
5. **Isolation & shell efficiency:** use `delegate_task` with `isolation: "worktree"` for code-editing subagents — never instruct subagents to create/remove manual worktrees under `/tmp/`. Run short/medium local builds and unit tests (`./mvnw test`, `flutter test`, `flutter analyze`) in foreground (no background wrapper + `until grep` polling; reserve background runs only for long full-suite E2E runs like `scripts/patrol/run.sh linux`). In Flutter repos, always run `flutter pub get` before `dart format --output=none --set-exit-if-changed` (without `.dart_tool/package_config.json`, `dart format` falls back to the wrong style and misses CI formatting). Subagents never wait on remote GitHub CI (`gh pr checks --watch`, `sleep` loops): after local tests pass, push, open the PR, and return immediately with `checks pending`. When delegating to `pi` or `opencode`, include a brief note to batch read-only inspection commands (`git status`, `git log`, `ls`) into a single bash call rather than one command per turn.
6. **First step of every brief:** `git fetch && git merge origin/<base>`; resolve conflicts before editing code.
7. **Close every brief with the two verifiable lines:** `bash flutter-workshop-front/scripts/patrol/impacted.sh --base origin/<base>` (no manual `grep` in `patrol_test/`) and `PR <URL>, head <SHA>, checks and reviews <state>, model <harness:model> effort <n>`.

## 3. Wave Code Review

All completed sub-PRs in a wave (`Easy`, `Medium`, and `Hard`, with green CI) are reviewed **in batch by a `Hard` model** before merging into `feature/<module-slug>` (and before `Human Gate / Review`). If a wave exceeds 3–4 PRs or ~1,000 diff lines, split into 2 batches (e.g., per repository).

- **Local integrated environment:** for each repo with sub-PRs in the wave, the reviewer creates a temporary detached-HEAD worktree (`git worktree add --detach <path> origin/feature/<module-slug>`), merges the wave's sub-branches with `git merge --no-ff`, and **removes the worktree** when done. When **2+ sub-PRs share a repo**, run build/tests once in the integrated worktree (for 1 sub-PR, PR CI is sufficient). Merge conflicts during assembly are not resolved by the reviewer — report them as a wave finding. The reviewer **never** edits code to fix issues, never pushes, and never merges on GitHub.
- **Reviewer input:** list of `(WORKS-<id>, PR URL, original brief, scripts/patrol/impacted.sh output)` for each sub-PR in the wave (verify adherence to the axioms, the brief's spec/visual reference, and whether any accidental contract/`Semantics` breakage should be restored in the PR itself).
- **Wave visual check (Frontend):** when a wave includes visual changes in `flutter-workshop-front`, the **Orchestrator** (in the disposable integrated worktree, respecting the rule that reviewers never commit/push) captures **real screenshots of the changed screens** (Desktop and Mobile, when applicable) — preferably via `./scripts/capture-screen.sh <scenario> --viewports desktop,mobile,360 --out <dir>` (or `test/support/baseline_capture.dart` in `scratch/` for unregistered screens; see [MOCKUP_GUIDE.md](./MOCKUP_GUIDE.md) §1) — and presents them to the user for visual validation before merging into `feature/<module-slug>`.
- **Reviewer output:** findings grouped **by `WORKS-<id>` / PR** + a **Cross-PR / Wave Integration** section (inconsistencies across PRs in the batch, explicitly cross-checking API DTOs/errors ↔ Flutter models/parsers when both are in the wave) + the two sections below:

**Judgment failures** — evidence-only (concrete finding → model decision that caused it), classified by root cause:

| Cause | Where to fix |
| :--- | :--- |
| Incomplete brief (coordinator did not decompose the axiom) | task-type template or this file |
| Undocumented convention | repo `AGENTS.md` |
| Model limit (was in the brief and still failed) | [MODEL_ROUTING.md](./MODEL_ROUTING.md) |
| Machine-verifiable | script in `scripts/` |
| One-off | nothing |

**Improvement suggestions** — target file + proposed text, or `none`. Reviewers do not edit `workshop-coord`: the coordinator logs suggestions in each Work Item's review comment and proposes the change to the user when a cause repeats or is severe. Approved wave PRs close in Plane and merge into `feature/<module-slug>`; only PRs with findings return to the agent with the same brief + findings (**max 2 rounds** on `Easy`/`Medium` — if unresolved, escalate to `Hard`, or `human-gate` if requirements are ambiguous). Re-checks by the `Hard` reviewer run in a new session and validate **only the fixed PRs**, without re-reviewing the entire wave.
