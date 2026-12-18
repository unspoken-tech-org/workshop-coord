# Template — Backend: Endpoint / Business Rule / Migration

Copy, fill in `<...>`, and delete what does not apply.

**Goal:** <one sentence> — `WORKS-<id>`
**Repo:** `workshop_rest_api` · base `<feature/...>` · PR into `<feature/...>` (never `main`, do not merge)
**Read first:** repo `AGENTS.md` and `CONVENTIONS.md`
**Scope:** allowed to edit `<files/packages>`; do not edit `<files/packages>`
**Before starting:** `git fetch && git merge origin/<base>`; resolve conflicts before editing.
**Decisions already made:**
- **HTTP contract:** `<method, route, exact request/response JSON, success and error status codes>`
- **API → Front compatibility:** additive (compatible with Frontend 1 version behind) *(or explicit expand/contract plan)*
- **Permissions / roles:** `<allowed roles and expected unauthorized response>`
- **Flyway:** `<none | create V<nn>__<slug>.sql | edit existing Module migration (not yet in PRD)>` *(never edit a migration already applied in PRD)*

**Questions to answer in the report:**
- Does the contract remain additively compatible with the Frontend 1 version behind?
- How are unauthorized/unprivileged requests blocked and what status/body do they return?
- Under retry/concurrency or mid-operation failure, do the transaction and database state stay consistent?
- Was a Flyway migration added/edited? Which file/version, and does it follow the unreleased-Module vs. PRD rule?
- Did any existing route, response field, or error code change (impacting `workshop-e2e-stack`)? *(If so, list under `## E2E impactado`.)*

**Acceptance test scenarios:**
- <happy-path>: <valid request> → <expected status, payload, and persisted effect>
- <validation>: <invalid payload/param> → <expected 4xx and error code/message>
- <authorization>: <user without role> → <expected 401/403>
- <concurrency/error>: <retry or intermediate failure> → <consistent state / rollback>
- <compatibility>: <client sending/reading previous format> → <continues working>

**Validation (focused local; full integration suite runs in PR CI):** `./gradlew spotlessApply && ./gradlew :apps:api:test --tests "*<Target>*" && ./gradlew :apps:api:test --tests "*ArchitectureTest" && bash scripts/lint-openapi.sh --no-export` *(add `:apps:api:integrationTests --tests "*<Target>IT"` when touching persistence/SQL/Flyway)*

**PR body required block:**
```markdown
## Agent Metadata
- Agent: <harness>:<model>
- Summary: <1-line summary of what changed>
```

**Report:** summary of changes; files changed; answers to the questions above; tests (which ones fail without the fix); Flyway migration indicator (`yes: <file>` or `no`); `## E2E impactado`; command outputs; final line `PR <URL>, head <SHA>, checks and reviews <state>, model <harness:model> effort <n>`.
