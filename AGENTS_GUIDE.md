# AGENTS.md Authoring & Refactoring Guide

Standard for creating or refactoring `AGENTS.md` files across `workshop-fe-be` repositories.
Automated checks live in [scripts/check-agents.sh](./scripts/check-agents.sh).

## 1. Triage Filter — Mandatory Code-First Gate (Before Adding Any Rule or Command)

Whenever a conversation proposes adding or changing a command or guideline in any `AGENTS.md`, **always run this Code-First Filter first** (and tell the user which candidate rules can become deterministic code before writing prose):

1. **Enforceable by deterministic code?** Do **not** add prose to `AGENTS.md`. Turn it into:
   - a wrapper script (`scripts/check-local.sh`, `scripts/check-*.sh`) for command order/flags or env-var traps;
   - an ArchUnit (`workshop_rest_api`) or `architecture_test.dart` (`flutter-workshop-front`) rule for forbidden code patterns;
   - a linter / CI workflow check / `.github/pull_request_template.md` block for contracts and PR metadata.
   Only keep a 1-line command pointer in `AGENTS.md` if the agent needs to know the script exists.
2. **Applies to more than one repository** (Git, PRs, Plane, deploys, commits, secrets/hygiene)? Put it in `workshop-coord/` (e.g., `GIT_AND_DEPLOY.md`) and link to it; never duplicate across repos.
3. **Detailed convention, code example, runbook, long table, or subfolder-only rule?** Put it in `CONVENTIONS.md`, a subfolder `AGENTS.md` (e.g., `patrol_test/AGENTS.md`), `docs/`, or `instructions/` and link it under `## Read On Demand`.
4. **Silent trap, destructive guardrail, or critical cross-repo contract that automation cannot check?** Add it to `## Critical Rules` (1–2 lines per bullet, swap in place when possible to avoid inflating line count).

## 2. Format & Budget

- **Language:** English for every `AGENTS.md` (and PR templates / `releases.md`).
- **Budget:** ≤ 85 lines and ≤ 5,000 bytes (enforced by `check-agents.sh`).
- **`CLAUDE.md` pointer:** Every repository root with an `AGENTS.md` must have a `CLAUDE.md` containing only `@AGENTS.md`.
- **Required sections:** `## Essential Commands` and `## Read On Demand` (plus `## Critical Rules` when non-empty).
- **Child repo pointers:** Every child repository root `AGENTS.md` must link to `../workshop-coord/GIT_AND_DEPLOY.md` and `../workshop-coord/templates/commits.md`.

## 3. Maintenance Hygiene

- **Revalidate against `main` first:** Never copy an existing rule without confirming it still matches current code and workflows.
- **Single-source templates:** Never copy `commits.md` into child repos—always link `../workshop-coord/templates/commits.md`.
- **No legacy links:** Never link to `planos/` or archived docs from active `AGENTS.md` or documentation files.
- **Register & verify:** When adding a new `AGENTS.md` (repo root or critical subfolder), add it to `AGENTS_FILES` (and `REPOS` if it is a new repo) in [scripts/check-agents.sh](./scripts/check-agents.sh), then run `bash workshop-coord/scripts/check-agents.sh`.

## 4. Template

```markdown
# AGENTS.md — <Scope> (<repo-name>)

Only what the code, `CONVENTIONS.md`, and tests/scripts do not tell you.

## Essential Commands

- Build / format / test: `<command>`
- Validate repo guardrails: `bash scripts/check-<repo>.sh`

## Critical Rules

- **<Trap or invariant>:** <1–2 concise lines on what breaks or is forbidden.>
- **Git & Human Gates:** Follow [workshop-coord/GIT_AND_DEPLOY.md](../workshop-coord/GIT_AND_DEPLOY.md).

## Read On Demand

| Before you... | Read |
| :--- | :--- |
| write or review code and tests | [CONVENTIONS.md](CONVENTIONS.md) |
| create a branch, open/merge a PR, or deploy | [workshop-coord/GIT_AND_DEPLOY.md](../workshop-coord/GIT_AND_DEPLOY.md) |
| commit | [workshop-coord/templates/commits.md](../workshop-coord/templates/commits.md) |
```
