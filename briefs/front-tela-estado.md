# Template — Frontend: Screen / State

Copy, fill in `<...>`, and delete what does not apply.

**Goal:** <one sentence> — `WORKS-<id>`
**Repo:** `flutter-workshop-front` · base `<feature/...>` · PR into `<feature/...>` (never `main`, do not merge)
**Read first:** repo `AGENTS.md`
**Scope:** allowed to edit `<files>`; do not edit `<files>`
**Before starting:** `git fetch && git merge origin/<base>`; resolve conflicts before editing.
**Decisions already made:** <architecture/approach>
**Layout & Visual Reference:** <approved hierarchy/containers; real screen/widget or sibling screen of the same archetype on `main`; components from `lib/widgets/design_system/` to reuse (`WsPageHeader`, `WsCard`, `WsDialog`, etc.) following `lib/core/design/ws_theme.dart`; Desktop vs Mobile; empty/loading/error states — or "no visual change". Do not invent new visual patterns outside the brief; meaningful visual gap → stop and flag `human-gate`>

**Questions to answer in the report:**
- If `<operation>` is triggered again while the previous one is still in flight, does the loader settle? Which result wins?
- With `<screen>` in edit mode / form filled, what does `<reload/navigation>` do to the user's data?
- If `<call>` fails, what remains visible on screen?
- Does any `Key` or comparison rely on object identity?
- Which `Semantics` identifiers, routes, or labels changed? Run `bash e2e-maestro/scripts/e2e-impactado.sh <base>..HEAD ../flutter-workshop-front` (or `nenhum`); use `grep` in `flows/` only for routes, labels, and endpoints.
- Was any layout/UX decision missing from the brief? If so, did you flag `human-gate` instead of inventing?

**Acceptance test scenarios:**
- <name>: <action> → <expected result>
- <race>: <action during loading> → loader settles
- <preservation>: <edit + reload> → user data preserved
- <error>: <failed call> → previous valid state preserved

**Validation:** `flutter pub get && dart format lib test && flutter analyze && flutter test`

**Report:** summary of changes; files changed; answers to the questions above; tests (which ones fail without the fix); `## E2E impactado`; command outputs; final line `PR <URL>, head <SHA>, checks and reviews <state>, model <harness:model> effort <n>`.
