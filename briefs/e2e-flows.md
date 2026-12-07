# Template — E2E: Maestro Flows

Copy, fill in `<...>`, and delete what does not apply.

**Goal:** <one sentence> — `WORKS-<id>`
**Repo:** `e2e-maestro` · base `<feature/...>` · PR into `<feature/...>` (never `main`, do not merge)
**Read first:** repo `AGENTS.md`
**Scope:** allowed to edit `<flows/scripts in e2e-maestro>`; **do not edit** `workshop_rest_api` or `flutter-workshop-front` (if a `Semantics(identifier:)` is missing in the Frontend, stop and report to the coordinator instead of using coordinates or fragile text selectors).
**Before starting:** `git fetch && git merge origin/<base>`; resolve conflicts before editing.
**Suite target:** stack running against `origin/feature/<module-slug>` (already synced with `origin/main` in both API and Frontend).
**Decisions already made:**
- **New flows (PRD):** `<list critical flows required by acceptance criteria>`
- **Impacted flows:** run `bash e2e-maestro/scripts/e2e-impactado.sh --range origin/main..origin/feature/<module-slug> --api ../workshop_rest_api --groups` and check routes/labels/endpoints changed in the PRD.
- **Authoring rules:** look up existing identifiers via `bash e2e-maestro/scripts/semantics-index.sh --filter <re>` before writing flows; always use `Semantics(identifier:)` (`id:`), never `point:`; register every new flow in a `scripts/run-suite.sh` group (`check-e2e.sh` blocks orphan flows and `id:` selectors missing in Flutter); respect sequential execution per stack with the default key (`run-matrix.sh --jobs 4`, `run-suite.sh --jobs N`, or `scripts/keygen.sh`); restore `proxy-mode.sh pass` if you change proxy mode; triage failures via `triage.sh` → `trace.sh` → `api-log.sh` (never read raw logs first).

## Impact-Based E2E Groups (Sub-PRs)

`bash e2e-maestro/scripts/e2e-impactado.sh --groups-only` translates the diff (Frontend, API, and `e2e-maestro` itself) into `run-suite.sh` groups — no manual `grep` and no hardcoded list in this brief:

```bash
# Sub-PR: run only what the diff impacts (1–2 min on the common path)
bash e2e-maestro/scripts/run-suite.sh \
  $(bash e2e-maestro/scripts/e2e-impactado.sh --range origin/main..HEAD \
      --api ../workshop_rest_api --groups-only)

# Same list without git diff (CI):
git diff --name-only origin/main...HEAD \
  | bash e2e-maestro/scripts/e2e-impactado.sh --files - --groups-only

# Report for the PR's "## E2E impactado" section:
bash e2e-maestro/scripts/e2e-impactado.sh --range origin/main..HEAD \
  --api ../workshop_rest_api --groups
```

- **Sub-PR:** record the returned group list in the report. `--groups-only` is never empty: when no app code changed (docs/README/unit tests only), it falls back to `smoke` (cheap sanity check outside the default matrix).
- **Full matrix is mandatory** when closing a Module into `main` and whenever the diff touches cross-cutting files (`lib/core/`, `lib/main.dart`, `lib/app_route.dart`, `pubspec.*`, API migrations, `scripts/`, seeds/scenarios, app boot). The script already returns the full matrix in those cases (and for any unmapped code path): do not bypass selection to "save" time.
- The path → group map and fallback rationale live in `e2e-maestro/docs/suite-paralela.md`; `bash e2e-maestro/scripts/test-e2e-impactado.sh` validates the map and runs inside `check-e2e.sh`.

## Optimization Guidelines (Non-Automatable)

`bash e2e-maestro/scripts/check-e2e.sh` enforces deterministic guardrails (50-command ceiling per flow, `extendedWaitUntil` ≤ 15,000 ms, no `waitForAnimationToEnd`, no `retry:`, no `tapOn` without `id:`, no blind `scroll`/`swipe`). These decisions remain with the flow author:

- **Shortest-path setup:** seed fixtures via API/scenario (`db/scenarios/*.sh` + `scripts/api.sh`, or SQL in `db/sql/scenarios/`) and use the UI only for what is under test. Creating setup records through the UI inside a flow testing something else doubles runtime without adding coverage.
- **1 flow = 1 journey:** one goal per flow; independent scenarios belong in separate flows (which `run-suite.sh` distributes across batches/workers) instead of one long chain with inherited state that also masks failure root causes.
- **Reuse the `base` group** when `seed = none`: flows needing no custom fixture belong in `BASE_FLOWS` (runs on the base reset) instead of opening a new group — each extra group costs another seed and reduces parallelism.
- **App reload is a hypothesis, not a step:** if a flow relaunches the app, it is proving persistence — annotate `# PERSISTENCE_RELOAD: <reason>` on the line before `launchApp`/`runFlow`; starting at the 2nd unjustified reload, `check-e2e.sh` fails. For in-flow navigation, use `subflows/nav_*.yaml` (they do not relaunch the app).
- **Negative assertions are business rules:** more than 2 `assertNotVisible` calls in the same flow require `# BUSINESS_RULE: <reason>`; prefer `extendedWaitUntil` on the real UI condition over fixed waits, and `scrollUntilVisible` over blind `scroll`/`swipe`.
- **Runtime target:** keep each flow under ~30 s (`run-suite.sh` WARN threshold) and add no new entries to the legacy allowlist `scripts/lint-allowlist.tsv`; if a flow exceeds the budget, optimize intra-flow navigation before raising timeouts.

**Questions to answer in the report:**
- Were all flows flagged by `e2e-impactado.sh` and PRD contract changes updated?
- Did any flow need `point:` or fragile text because a `Semantics(identifier:)` was missing in the Frontend? *(If so, stop and report which identifier is missing.)*
- Did the full E2E matrix pass against `feature/<module-slug>`?

**Acceptance flows / scenarios:**
- <new-or-updated-flow.yaml>: <main step> → <expected final assertion>

**Validation:** `FRONT_DIR=<frontend-path> bash e2e-maestro/scripts/check-e2e.sh` (pass `FRONT_DIR` when in a worktree so check `4m` for `Semantics` does not `SKIP`), `bash e2e-maestro/scripts/doctor.sh` (before driving the stack), `bash e2e-maestro/scripts/run-flow.sh <flow>` for each new/updated flow, and full E2E matrix (`bash e2e-maestro/scripts/run-matrix.sh --jobs 4 [--api-dir ... --front-dir ... --session ...]`, or `run-suite.sh --jobs 4` if `w1` is already up).

**Report:** created/updated flows; files changed; answers to the questions above; `check-e2e.sh` and E2E matrix results; final line `PR <URL>, head <SHA>, checks and reviews <state>, model <harness:model> effort <n>`.

## `ocom` Group (WAHA) on Ephemeral Workers

The `ocom` group (commercial service-order operations) is the only group that runs with automated WhatsApp enabled: `scripts/waha-group.sh up` boots Fake WAHA and restarts the worker's API with `WHATSAPP_PROVIDER=waha`; `down` then restarts the API back in `noop`. That is **two API boots** per group run. On an ephemeral worker that the suite immediately tears down afterward, the second boot is wasted — since WORKS-69, `run-suite.sh` can skip it.

**What `run-suite.sh --jobs N` guarantees automatically** (no manual action needed):

- `ocom` is always the **last** group in its worker's queue (`G` runs right before it);
- with 2+ active workers, `ocom` **never lands on `w1`** (the only worker the suite keeps alive) — it goes to an ephemeral worker `k >= 2`;
- as the last group of an ephemeral worker (API booted by this run, without `--keep-workers`), teardown runs with `E2E_WAHA_SKIP_TEARDOWN_REBOOT=1`: it stops Fake WAHA and clears `waha-group.state`, but skips restarting the API — `workers-down.sh` tears it down immediately (1 boot saved; logged by the worker).

**Rules for agents and developers:**

- **Never** export `E2E_WAHA_SKIP_TEARDOWN_REBOOT=1` manually on a reused worker, on `w1`, with `E2E_KEEP_WORKERS=1`/`--keep-workers`, or during manual runs (`waha-group.sh up … down`): without the restore reboot, the API remains configured with `WHATSAPP_PROVIDER=waha` pointing to a dead Fake WAHA, causing false failures in every flow expecting `noop`/`DISABLED`. When unset (or `=0`), `down` performs full teardown, which is the right default outside ephemeral workers.
- Only use this variable when the API is guaranteed to be torn down immediately afterward (e.g., `workers-down.sh --only <k>`). It is a timing optimization, not a steady state.
- **Never run anything after `ocom` with teardown reboot skipped** — especially `ocomoff` (blocks when WhatsApp is disconnected): it requires the API in `noop` and must run **before** `ocom`. If running both on a single worker, pass them in order `ocomoff ocom` (the parallel scheduler already does this) with full teardown enabled, or run `ocomoff` in a prior run.
- Standalone flows needing WAHA still use `waha-group.sh up`, `run-flow.sh …`, `waha-group.sh down` (without the variable).
- **Validation** (does not touch the stack): `bash e2e-maestro/scripts/test-lpt.sh` (`ocom` ordering/scheduling), `bash e2e-maestro/scripts/tests/test-waha-teardown.sh` (teardown branches), and `bash e2e-maestro/scripts/check-e2e.sh`, which runs both.
