# Template — Frontend: Screen / State

Copy, fill in `<...>`, and delete what does not apply.

**Goal:** <one sentence> — `WORKS-<id>`
**Repo:** `flutter-workshop-front` · base `<feature/...>` · PR into `<feature/...>` (never `main`, do not merge)
**Read first:** repo `AGENTS.md` and `CONVENTIONS.md`
**Scope:** allowed to edit `<files>`; do not edit `<files>`
**Before starting:** `git fetch && git merge origin/<base>`; resolve conflicts before editing.
**Decisions already made:** <architecture/approach; if adding mutually exclusive fields to a query/filter model, normalize them in the constructor too, not only `copyWith`, and test the combined call>
**Layout & Visual Reference:** <approved hierarchy/containers or Phase 1 approved mockup; real screen/widget or sibling screen of the same archetype on `main`; components from `lib/widgets/design_system/` to reuse (`WsPageHeader`, `WsCard`, `WsDialog`, etc.) following `lib/core/design/ws_theme.dart`; Desktop vs Mobile; empty/loading/error states — or "no visual change". Do not invent new visual patterns outside the brief; meaningful visual gap → stop and flag `human-gate`. Do not capture ad-hoc screenshots here: visual capture runs once per wave in the Orchestrator's Wave visual check.>

**Questions to answer in the report:**
- If `<operation>` is triggered again while the previous one is still in flight, does the loader settle? Which result wins?
- With `<screen>` in edit mode / form filled, what does `<reload/navigation>` do to the user's data?
- If `<call>` fails, what remains visible on screen?
- Does any `Key` or comparison rely on object identity?
- Which `Semantics` identifiers, routes, or labels changed? Run `bash flutter-workshop-front/scripts/patrol/impacted.sh --base origin/<base>` (or `nenhum`); no manual `grep` in `patrol_test/`.
- Was any layout/UX decision missing from the brief? If so, did you flag `human-gate` instead of inventing?

**Acceptance test scenarios:**
- <name>: <action> → <expected result>
- <race>: <action during loading> → loader settles
- <preservation>: <edit + reload> → user data preserved
- <error>: <failed call> → previous valid state preserved
- *(Mobile UI)* <responsive>: width `360px` + high `textScaleFactor` → no overflow
- *(Mobile bottom sheet)* <edge-to-edge>: `MediaQuery.viewPadding.bottom > 0` → bottom actions clear the Android navigation bar

**Validation (focused local; full suite runs in PR CI):** `bash scripts/check-local.sh --fix <changed_tests>` *(single command: auto-runs `flutter pub get` if needed, `dart format`, `flutter analyze`, and `<changed_tests> test/architecture/architecture_test.dart`)*

**PR body required block:**
```markdown
## Agent Metadata
- Agent: <harness>:<model>
- Summary: <1-line summary of what changed>
```

**Report:** summary of changes; files changed; answers to the questions above; tests (which ones fail without the fix); `## E2E impactado`; command outputs; final line `PR <URL>, head <SHA>, checks and reviews <state>, model <harness:model> effort <n>`.
