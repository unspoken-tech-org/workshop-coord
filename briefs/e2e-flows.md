# Template — E2E: Patrol Tests

Copy, fill in `<...>`, and delete what does not apply.

**Goal:** <one sentence> — `WORKS-<id>`
**Repo:** `flutter-workshop-front` (`patrol_test/`, `scripts/patrol/`) — and `workshop-e2e-stack` (`db/scenarios/`) only if new seed data is required · base `<feature/...>` · PR into `<feature/...>` (never `main`, do not merge)
**Read first:** `flutter-workshop-front/AGENTS.md` and `workshop-e2e-stack/AGENTS.md`
**Scope:** allowed to edit `<patrol_test/<group>/*>` (and `workshop-e2e-stack/db/scenarios/*` if needed); **do not edit** `workshop_rest_api` or `flutter-workshop-front/lib/` (if a `Semantics(identifier:)` is missing in the Frontend, stop and report to the coordinator instead of using fragile text selectors).
**Before starting:** `git fetch && git merge origin/<base>`; resolve conflicts before editing.
**Suite target:** `workshop-e2e-stack` stack running against `origin/feature/<module-slug>` (already synced with `origin/main` in both API and Frontend).
**Decisions already made:**
- **New tests (PRD):** `<list critical journeys required by acceptance criteria>`
- **Impacted groups:** run `bash flutter-workshop-front/scripts/patrol/impacted.sh --base origin/main` and check routes/labels/endpoints changed in the PRD.
- **Authoring rules:** always use `Semantics(identifier:)` via `patrol_test/support/` helpers (`byId`, `tapId`, `type`, `pick`, `seeValue`); run `bash flutter-workshop-front/scripts/patrol/check-ids.sh` to guarantee zero orphan IDs; restore `proxy-mode.sh pass` if you change proxy mode; inspect failures via `workshop-e2e-stack/scripts/trace.sh` and `workshop-e2e-stack/scripts/api-log.sh`.

## Impact-Based E2E Groups (Sub-PRs)

`bash flutter-workshop-front/scripts/patrol/impacted.sh` translates changed files into Patrol groups — no manual `grep` and no hardcoded list in this brief:

```bash
# Sub-PR: run only impacted Patrol groups on Linux
cd flutter-workshop-front
E2E_DIR=../workshop-e2e-stack bash scripts/patrol/run.sh linux \
  $(bash scripts/patrol/impacted.sh --base origin/main)

# Same list from stdin:
git diff --name-only origin/main...HEAD \
  | bash scripts/patrol/impacted.sh --stdin
```

- **Sub-PR:** record the returned group list in the report. When no app code changed (docs/README/unit tests only), `impacted.sh` falls back to `customers_base`.
- **Full suite is mandatory** when closing a Module into `main` and whenever the diff touches cross-cutting files (`lib/core/`, `lib/main.dart`, `lib/app_route.dart`, `pubspec.*`, `patrol_test/support/*`, API migrations, seeds/scenarios). `impacted.sh` already returns all 16 groups in those cases.

## Authoring Guidelines

- **Shortest-path setup:** seed fixtures via `workshop-e2e-stack/db/scenarios/*.sh` + `scripts/api.sh` (or SQL) and use the UI only for what is under test.
- **1 file = 1 focused journey:** keep tests isolated and deterministic; reuse `customers_base` when no custom fixture is needed (`seed = none`).
- **WAHA (`commercial_whatsapp`):** `scripts/patrol/run.sh` automatically manages `waha-group.sh up` / `down` for `commercial_whatsapp`. Never export `E2E_WAHA_SKIP_TEARDOWN_REBOOT=1` on a reused stack where `commercial_offline` or other `noop` groups will run afterward.

**Questions to answer in the report:**
- Were all groups flagged by `scripts/patrol/impacted.sh` and PRD contract changes updated?
- Did any test need a fragile text selector because a `Semantics(identifier:)` was missing in `lib/`? *(If so, stop and report which identifier is missing.)*
- Did the full Patrol Linux suite pass against `feature/<module-slug>`?

**Acceptance tests / scenarios:**
- `<group>/<test_file>_test.dart`: <main step> → <expected final assertion>

**Validation:**
- `dart format --output=none --set-exit-if-changed patrol_test`
- `flutter analyze patrol_test`
- `bash scripts/patrol/check-ids.sh && bash scripts/patrol/test-check-ids.sh && bash scripts/patrol/test-impacted.sh`
- `bash ../workshop-e2e-stack/scripts/doctor.sh`
- `E2E_DIR=../workshop-e2e-stack bash scripts/patrol/run.sh linux` (full suite for Module close, or impacted groups for sub-PR)

**PR body required block:**
```markdown
## Agent Metadata
- Agent: <harness>:<model>
- Summary: <1-line summary of what changed>
```

**Report:** created/updated tests; files changed; answers to the questions above; static checks and Patrol Linux results; final line `PR <URL>, head <SHA>, checks and reviews <state>, model <harness:model> effort <n>`.
