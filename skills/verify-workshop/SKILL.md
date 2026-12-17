---
name: verify-workshop
description: "Verify real end-to-end behavior of the Workshop app (Patrol Linux/Web + Spring Boot API + isolated tmpfs PostgreSQL) using the workshop-e2e-stack stack. Use during Phase 4 integration/QA, exploratory checks, backend-only API verification, or before human-gate sign-off."
---

# Verify Workshop (E2E & Real-App Proof)

Run every command from the workspace root (`workshop-fe-be`). Never point verification at QA, PRD, or the developer's main database.

## 1. Surface & Isolation

- **Full-stack surface (default):** Patrol Linux desktop (headless KWin, primary gate) or Flutter Web → Fault Proxy (`http://127.0.0.1:$E2E_PROXY_PORT`) → Spring Boot API (JAR cached by SHA in `~/.cache/workshop-e2e-stack/api-jars/`) → isolated `tmpfs` PostgreSQL (`127.0.0.1:5545/workshop_db`) + S3 gateway (`db-up.sh`).
- **Worktrees & parallel sessions:** override target checkouts with caller-exported `API_DIR` / `E2E_DIR`, and isolate concurrent sessions on the same host with `E2E_SESSION_ID=<slug>` (avoids `portless` route collisions).
- **Backend-only surface (`--backend-only`):** Spring Boot API + `tmpfs` PostgreSQL (use for Wave 1 API changes before UI exists).
- **Concurrency rule:** `AuthService.authenticate` increments `token_version` even for `ADMIN` keys. Never run two E2E runs concurrently against the same stack/DB with `E2E_ADMIN_API_KEY`; use dedicated keys via `workshop-e2e-stack/scripts/keygen.sh` or separate `E2E_RUNS_DIR`/ports.
- **Secrets hygiene:** Never print `.env` or `E2E_ADMIN_API_KEY` in logs or reports.

## 2. Launch

First time only, ensure `workshop-e2e-stack/.env` exists (`cp -n workshop-e2e-stack/.env.example workshop-e2e-stack/.env`).

### Full E2E stack (DB + S3 + API + Proxy)

```bash
bash workshop-e2e-stack/scripts/db-up.sh
bash workshop-e2e-stack/scripts/api-start.sh                # or: --ref <branch|tag|sha> | /path/to/worktree
bash workshop-e2e-stack/scripts/db-seed.sh --reset          # waits for Flyway schema, resets & seeds base data
bash workshop-e2e-stack/scripts/proxy-start.sh
```

### Backend-only (API + DB)

```bash
bash workshop-e2e-stack/scripts/db-up.sh
bash workshop-e2e-stack/scripts/api-start.sh                # or: --ref <branch|tag|sha>
bash workshop-e2e-stack/scripts/db-seed.sh --reset
```

**Ready means usable:** `api-start.sh` waits for `/actuator/health`, `db-seed.sh --reset` confirms Flyway migrations + base seed, and `proxy-start.sh` confirms the fault proxy is listening in `pass` mode. Confirm with **Doctor** before driving.

## 3. Doctor (Run First)

Run the read-only health check before driving any scenario or whenever behavior looks off:

```bash
bash workshop-e2e-stack/scripts/doctor.sh                   # full stack + effective context
bash workshop-e2e-stack/scripts/doctor.sh --context-only    # effective stack context only (offline/read-only)
bash workshop-e2e-stack/scripts/doctor.sh --backend-only    # API + DB only
```

`doctor.sh` verifies PostgreSQL, Flyway version, base seed, `E2E_ADMIN_API_KEY` (via read-only SHA-256 lookup in `api_keys` — never increments `token_version`), API `/actuator/health`, and proxy mode (`pass`). Do not drive a stack if `doctor.sh` exits non-zero.

## 4. Drive

### UI flows (Patrol — Linux primary, Web optional)

- Always use stable `Semantics(identifier:)` selectors (`byId`, `tapId`, `type`, `pick`, `seeValue`). Validate all Patrol references against `lib/` with:
  ```bash
  bash flutter-workshop-front/scripts/patrol/check-ids.sh
  ```
- Impacted groups from a diff (sub-PRs):
  ```bash
  cd flutter-workshop-front
  E2E_DIR=../workshop-e2e-stack bash scripts/patrol/run.sh linux \
    $(bash scripts/patrol/impacted.sh --base origin/main)
  ```
- Single group, single test file, or full Linux suite (16 groups / 73 tests):
  ```bash
  cd flutter-workshop-front
  E2E_DIR=../workshop-e2e-stack bash scripts/patrol/run.sh linux customers_base
  E2E_DIR=../workshop-e2e-stack bash scripts/patrol/run.sh linux patrol_test/customers_base/customers_smoke_test.dart
  E2E_DIR=../workshop-e2e-stack bash scripts/patrol/run.sh linux
  ```
- Parallel Linux mode (`--jobs N`, N 1 to 3, after the platform; `--jobs=2` is rejected; `web` and `all` reject N > 1):
  ```bash
  cd flutter-workshop-front
  E2E_DIR=../workshop-e2e-stack bash scripts/patrol/run.sh linux --jobs 3 [groups...]
  ```
  Use `--jobs 3` for the full suite (about 6 to 7 min with 3 workers vs about 16 min serial); use serial for one group, since a group is never split between workers. Only `db-up.sh` must be up: each worker creates its own API, proxy, database, bucket and KWin, without touching the open stack. Requires 3 GB available memory per worker (`PATROL_SKIP_MEMORY_CHECK=1` skips the check) and one parallel run per user at a time (a second exits 2). The API under test (`API_DIR`, else the open stack's checkout, else the stack default) is printed at start: check it. Logs go to `build/patrol/w<k>/` (deleted at the start of the next `--jobs` run; serial logs stay in `build/patrol/`). Exit status: 0 all passed, 1 a test failed, 2 something could not run (2 wins over 1); interrupted 130/143. Ctrl+C cleans up; after `kill -9` the next `--jobs` run cleans up. See [quickstart](../../../workshop-e2e-stack/docs/quickstart.md) for `worker.sh up|down <k>`, worker database/bucket names, cache cleanup, and stop-command warnings.
- If you manually change fault proxy mode (`502`, `403html`, `403json`, `refresh400`), always restore:
  ```bash
  bash workshop-e2e-stack/scripts/proxy-mode.sh pass
  ```

### Backend-only HTTP & DB checks

Use `api.sh` (provisions its own `e2e-scenario-data` ADMIN key so it never invalidates the app session) and `sql.sh`:

```bash
bash workshop-e2e-stack/scripts/api.sh GET "/v1/customers/lookup?q=AP-0001"
bash workshop-e2e-stack/scripts/sql.sh "SELECT id, status FROM devices ORDER BY id DESC LIMIT 5;"
```

### Failure triage (context economy)

Never dump raw `.runs/proxy-trace.jsonl` or full `api.log`. Use the lean inspection scripts (and Patrol logs under `flutter-workshop-front/build/patrol/`):

```bash
bash workshop-e2e-stack/scripts/trace.sh
bash workshop-e2e-stack/scripts/api-log.sh
```

## 5. Evidence (Survives Cleanup)

Proof artifacts must be saved under `workshop-e2e-stack/.evidence/<run-id>/` (gitignored, never deleted by teardown):

```bash
EVIDENCE_DIR="workshop-e2e-stack/.evidence/$(date +%Y%m%d-%H%M%S)-<slug>"
mkdir -p "$EVIDENCE_DIR"
```

**Proof standards:**
1. Exercise the real user path (UI via Patrol or real HTTP endpoint — never internal setters or test-only shortcuts).
2. Capture **action + resulting state + side effect**:
   - **UI/Flow proof:** Patrol output/summary (`scripts/patrol/run.sh` output / `build/patrol/` logs) and screenshots when applicable.
   - **HTTP proof:** relevant request/response via `trace.sh` (or `api.sh` response JSON).
   - **Persistence/side-effect proof:** read-only DB query output via `sql.sh` confirming inserted/updated rows.
3. For negative/filter checks, include at least one record outside the filter criteria to prove exclusion.

## 6. Cleanup

Tear down only the processes started by this stack (PID-based scripts; never `pkill` by process name). Run cleanup even after failed iterations so ports/routes/containers are not stranded:

```bash
bash workshop-e2e-stack/scripts/proxy-stop.sh
bash workshop-e2e-stack/scripts/api-stop.sh
# Shared by the normal stack and every --jobs worker: db-down.sh and stack-down.sh break any stack or parallel run in progress.
bash workshop-e2e-stack/scripts/db-down.sh
```

- `proxy-stop.sh` and `api-stop.sh` stop only the component of the current `E2E_RUNS_DIR` stack (normal, or worker `<k>` with its `worker.env` loaded).
- `worker.sh down <k>` stops only worker `<k>`, its database `workshop_db_w<k>` and its bucket `e2e-photos-patrol-w<k>`.
- `db-down.sh` removes the shared Postgres/S3 containers, breaking every stack and `--jobs` run. `stack-down.sh` also stops the normal stack and runs `stack-procs.sh kill --all` (which kills worker proxies and Fake WAHAs too). Do not run either during a parallel run. Full table: [quickstart](../../../workshop-e2e-stack/docs/quickstart.md#4-inspeção-e-teardown).

After cleanup, verify `portless list` has no leftover routes from your session and that the proof survived (`ls -la "$EVIDENCE_DIR"`).
