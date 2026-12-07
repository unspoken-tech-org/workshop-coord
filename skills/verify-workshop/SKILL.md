---
name: verify-workshop
description: "Verify real end-to-end behavior of the Workshop app (Flutter Web + Spring Boot API + isolated tmpfs PostgreSQL) using the e2e-maestro harness. Use during Phase 4 integration/QA, exploratory checks, backend-only API verification, or before human-gate sign-off."
---

# Verify Workshop (E2E & Real-App Proof)

Run every command from the workspace root (`workshop-fe-be`). Never point verification at QA, PRD, or the developer's main database.

## 1. Surface & Isolation

- **Full-stack surface (default):** Flutter Web (`https://w1-web.<session>.localhost` via `portless` HTTPS when in `PATH`, or `http://localhost:3000` with `E2E_USE_PORTLESS=0`) → Fault Proxy → Spring Boot API (JAR cached by SHA in `~/.cache/e2e-maestro/api-jars/`) → isolated `tmpfs` PostgreSQL (`127.0.0.1:5545/workshop_db`).
- **Web mode (`E2E_WEB_MODE`):** defaults to `profile` (single SHA-cached `flutter build web --profile` served per worker via `scripts/web-server.py` with `window.__E2E_CONFIG__`); opt out to legacy `flutter run` via `E2E_WEB_MODE=dev`.
- **Worktrees & parallel sessions:** override target checkouts with caller-exported `API_DIR`, `FRONT_DIR`, and isolate concurrent sessions on the same host with `E2E_SESSION_ID=<slug>` (avoids `portless` route collisions).
- **Backend-only surface (`--backend-only`):** Spring Boot API + `tmpfs` PostgreSQL (use for Wave 1 API changes before UI exists).
- **Concurrency rule:** `AuthService.authenticate` increments `token_version` even for `ADMIN` keys. Never run two flows concurrently against the same stack/DB with `E2E_ADMIN_API_KEY`. For parallel runs, use `run-suite.sh --jobs N` (separate DB/ports/`E2E_RUNS_DIR`) or dedicated keys via `e2e-maestro/scripts/keygen.sh`.
- **Secrets hygiene:** Never print `.env` or `E2E_ADMIN_API_KEY` in logs or reports.

## 2. Launch

First time only, ensure `e2e-maestro/.env` exists (`cp -n e2e-maestro/.env.example e2e-maestro/.env`).

### Full stack (UI + API + DB)

```bash
bash e2e-maestro/scripts/db-up.sh
bash e2e-maestro/scripts/api-start.sh                # or: --ref <branch|tag|sha> | /path/to/worktree
bash e2e-maestro/scripts/db-seed.sh --reset          # waits for Flyway schema, resets & seeds base data
bash e2e-maestro/scripts/proxy-start.sh
bash e2e-maestro/scripts/web-start.sh                # or: --no-dev-key (to test /setup & auth flows)
```

### Backend-only (API + DB)

```bash
bash e2e-maestro/scripts/db-up.sh
bash e2e-maestro/scripts/api-start.sh                # or: --ref <branch|tag|sha>
bash e2e-maestro/scripts/db-seed.sh --reset
```

**Ready means usable:** `api-start.sh` waits for `/actuator/health`, `db-seed.sh --reset` confirms Flyway migrations + base seed, and `web-start.sh` waits for HTTP 200 on the served bundle (`web-server.py` with `window.__E2E_CONFIG__` in default `E2E_WEB_MODE=profile`, or `"is being served at"` in legacy `E2E_WEB_MODE=dev`). Confirm with **Doctor** before driving.

## 3. Doctor (Run First)

Run the read-only health check before driving any scenario or whenever behavior looks off:

```bash
bash e2e-maestro/scripts/doctor.sh                   # full stack + effective context
bash e2e-maestro/scripts/doctor.sh --context-only    # effective stack context only (offline/read-only)
bash e2e-maestro/scripts/doctor.sh --backend-only    # API + DB only
```

`doctor.sh` verifies PostgreSQL, Flyway version, base seed, `E2E_ADMIN_API_KEY` (via read-only SHA-256 lookup in `api_keys` — never increments `token_version`), API `/actuator/health`, proxy mode (`pass`), and Flutter Web readiness. Do not drive a stack if `doctor.sh` exits non-zero.

## 4. Drive

### UI flows (Maestro + Flutter Web)

- Always use stable `Semantics(identifier:)` selectors (`id:`); never use `point:` coordinates. Lookup available IDs deterministically with `bash e2e-maestro/scripts/semantics-index.sh --filter <pattern>`.
- Impacted groups/flows from a Front/API diff (use `--groups-only` on sub-PRs; full matrix on Module close):
  ```bash
  bash e2e-maestro/scripts/e2e-impactado.sh --range origin/main..HEAD --api ../workshop_rest_api --groups
  bash e2e-maestro/scripts/run-suite.sh $(bash e2e-maestro/scripts/e2e-impactado.sh --range origin/main..HEAD --api ../workshop_rest_api --groups-only)
  ```
- Single flow or quick smoke (5 high-coverage flows):
  ```bash
  bash e2e-maestro/scripts/run-flow.sh e2e-maestro/flows/<flow>.yaml
  bash e2e-maestro/scripts/run-suite.sh smoke
  ```
- Full suite or targeted groups (parallel workers — `--jobs 4` is the validated sweet spot, with `ocom` scheduled last on an ephemeral worker). Prefer `run-matrix.sh` for 1-command bootstrap/teardown in worktrees (starts only missing `w1` processes, tears down only what it started, never touches `e2e-maestro-db`):
  ```bash
  bash e2e-maestro/scripts/run-matrix.sh --jobs 4 [--api-dir <dir> --front-dir <dir> --session <id>]
  # Or if Worker 1 is already up:
  bash e2e-maestro/scripts/run-suite.sh --jobs 4
  ```
- Focus-flake diagnostic: if a new flow fails with `no focused element` on `inputText`/`eraseText`, re-test with `MAESTRO_WEB_POINTER_MOVE_MODE=fixed` to confirm whether selective pointer-move (`default: selective`) caused it.
- If a flow changes fault proxy mode (`502`, `403html`, `403json`, `refresh400`), always restore:
  ```bash
  bash e2e-maestro/scripts/proxy-mode.sh pass
  ```

### Backend-only HTTP & DB checks

Use `api.sh` (provisions its own `e2e-scenario-data` ADMIN key so it never invalidates the Flutter Web session) and `sql.sh`:

```bash
bash e2e-maestro/scripts/api.sh GET "/v1/customers/lookup?q=AP-0001"
bash e2e-maestro/scripts/sql.sh "SELECT id, status FROM devices ORDER BY id DESC LIMIT 5;"
```

### Failure triage (context economy)

Never dump raw `.runs/proxy-trace.jsonl`, `maestro.log`, `commands.json`, or full `api.log`/`web.log`. Use the lean chain (`triage.sh` also emits deterministic section-4 hints: `MAESTRO_WEB_POINTER_MOVE_MODE=fixed` on focus/input failures and `semantics-index.sh` on missing selectors):

```bash
bash e2e-maestro/scripts/triage.sh
bash e2e-maestro/scripts/trace.sh
bash e2e-maestro/scripts/api-log.sh
```

## 5. Evidence (Survives Cleanup)

Proof artifacts must be saved under `e2e-maestro/.evidence/<run-id>/` (gitignored, never deleted by teardown):

```bash
EVIDENCE_DIR="e2e-maestro/.evidence/$(date +%Y%m%d-%H%M%S)-<slug>"
mkdir -p "$EVIDENCE_DIR"
```

**Proof standards:**
1. Exercise the real user path (UI or real HTTP endpoint — never internal setters or test-only shortcuts).
2. Capture **action + resulting state + side effect**:
   - **UI/Flow proof:** Maestro output/summary (`triage.sh` or `run-flow.sh` output) and screenshots (for UI/visual verification).
   - **HTTP proof:** relevant request/response via `trace.sh` (or `api.sh` response JSON).
   - **Persistence/side-effect proof:** read-only DB query output via `sql.sh` confirming inserted/updated rows.
3. For negative/filter checks, include at least one record outside the filter criteria to prove exclusion.

## 6. Cleanup

Tear down only the processes started by this stack (PID-based scripts; never `pkill` by process name). Run cleanup even after failed iterations so ports/routes/containers are not stranded:

```bash
bash e2e-maestro/scripts/workers-down.sh   # if --jobs was used
bash e2e-maestro/scripts/web-stop.sh
bash e2e-maestro/scripts/proxy-stop.sh
bash e2e-maestro/scripts/api-stop.sh
# Only run db-down.sh if no other session/worktree on this host is using e2e-maestro-db:
bash e2e-maestro/scripts/db-down.sh
```

After cleanup, verify `portless list` has no leftover routes from your session and that the proof survived (`ls -la "$EVIDENCE_DIR"`).
