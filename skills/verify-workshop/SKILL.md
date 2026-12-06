---
name: verify-workshop
description: "Verify real end-to-end behavior of the Workshop app (Flutter Web + Spring Boot API + isolated tmpfs PostgreSQL) using the e2e-maestro harness. Use during Phase 4 integration/QA, exploratory checks, backend-only API verification, or before human-gate sign-off."
---

# Verify Workshop (E2E & Real-App Proof)

Run every command from the workspace root (`workshop-fe-be`). Never point verification at QA, PRD, or the developer's main database.

## 1. Surface & Isolation

- **Full-stack surface (default):** Flutter Web (`http://localhost:3000`) → Fault Proxy (`127.0.0.1:8086`) → Spring Boot API (`127.0.0.1:8085`) → isolated `tmpfs` PostgreSQL (`127.0.0.1:5545/workshop_db`).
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

**Ready means usable:** `api-start.sh` waits for `/actuator/health`, `db-seed.sh --reset` confirms Flyway migrations + base seed, and `web-start.sh` waits for `is being served at` + HTTP 200. Confirm with **Doctor** before driving.

## 3. Doctor (Run First)

Run the read-only health check before driving any scenario or whenever behavior looks off:

```bash
bash e2e-maestro/scripts/doctor.sh                   # full stack
bash e2e-maestro/scripts/doctor.sh --backend-only    # API + DB only
```

`doctor.sh` verifies PostgreSQL, Flyway version, base seed, `E2E_ADMIN_API_KEY` (via read-only SHA-256 lookup in `api_keys` — never increments `token_version`), API `/actuator/health`, proxy mode (`pass`), and Flutter Web readiness. Do not drive a stack if `doctor.sh` exits non-zero.

## 4. Drive

### UI flows (Maestro + Flutter Web)

- Always use stable `Semantics(identifier:)` selectors (`id:`); never use `point:` coordinates.
- Impacted flows from a Front diff:
  ```bash
  bash e2e-maestro/scripts/e2e-impactado.sh origin/main..HEAD flutter-workshop-front
  ```
- Single flow or quick smoke (5 high-coverage flows):
  ```bash
  bash e2e-maestro/scripts/run-flow.sh e2e-maestro/flows/<flow>.yaml
  bash e2e-maestro/scripts/run-suite.sh smoke
  ```
- Full suite or targeted groups (parallel workers when needed):
  ```bash
  bash e2e-maestro/scripts/run-suite.sh --jobs 2
  ```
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

Never dump raw `.runs/proxy-trace.jsonl`, `maestro.log`, `commands.json`, or full `api.log`/`web.log`. Use the lean chain:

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

Tear down only the processes started by this stack (PID-based scripts; never `pkill` by process name). Run cleanup even after failed iterations so ports/containers are not stranded:

```bash
bash e2e-maestro/scripts/workers-down.sh   # if --jobs was used
bash e2e-maestro/scripts/web-stop.sh
bash e2e-maestro/scripts/proxy-stop.sh
bash e2e-maestro/scripts/api-stop.sh
bash e2e-maestro/scripts/db-down.sh
```

After cleanup, verify the proof survived (`ls -la "$EVIDENCE_DIR"`).
