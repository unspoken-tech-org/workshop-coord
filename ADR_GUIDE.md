# ADR Guide (Architecture Decision Records)

ADRs capture **durable, cross-cutting architectural decisions** that are not obvious from reading code alone. They live in Git so agents and humans can verify *why* a pattern exists without re-debating it.

## 1. When to Create an ADR (and When Not To)

- **Create an ADR:** durable patterns affecting multiple modules or repos (e.g., auth/session model, write/read persistence split, state management pattern, cross-repo API contract conventions, DB locking strategy).
- **Do NOT create an ADR:** single-feature business rules (put in `PRD.md`), UI layout choices (put in `PRD.md` / `CONVENTIONS.md`), bugfixes, or temporary migration steps.
- **Where it lives:**
  - Repo-specific decision: `<repo>/docs/adr/XXXX-kebab-slug.md` + `<repo>/docs/adr/INDEX.md`
  - Cross-repo decision: `workshop-coord/docs/adr/XXXX-kebab-slug.md` + `workshop-coord/docs/adr/INDEX.md`

## 2. Anti-Conflict Rules for Agents

Old ADRs become harmful if agents read superseded rules and apply them to new code. Enforce these four rules strictly:

1. **Mandatory `INDEX.md` (read first):** every `docs/adr/` directory has an `INDEX.md` with two separate tables: **Active (`Accepted`)** at the top, and **Historical (`Superseded` / `Deprecated`)** at the bottom. Agents read `INDEX.md` first — **never blind-glob `docs/adr/*.md`**.
2. **Same-PR Supersede Rule:** when a new ADR conflicts with or replaces an older ADR, the PR adding the new ADR **must in the same commit**:
   - change the old ADR's header to `Status: Superseded by [ADR-XXXX](./XXXX-slug.md)`;
   - insert a top banner on line 1 of the old ADR: `> **SUPERSEDED by ADR-XXXX — do not follow for new code.**`;
   - move the old ADR from the Active table to the Historical table in `INDEX.md`.
3. **`origin/main` code always wins:** if an `Accepted` ADR ever contradicts current `main` code or `CONVENTIONS.md`, follow `main` and mark the stale ADR `Deprecated` / `Superseded`.
4. **On-demand loading only:** never bulk-load ADRs into every brief. Link only the specific active ADR from `AGENTS.md` / `CONVENTIONS.md` or cite it explicitly in the Work Item brief.

## 3. Minimal ADR Template

```markdown
# ADR-XXXX: <Short Decision Title>

- **Status:** Accepted *(or `Superseded by [ADR-YYYY](./YYYY-slug.md)` / `Deprecated`)*
- **Date:** YYYY-MM-DD
- **Scope:** `<repo or cross-repo area>`
- **Supersedes:** `none` *(or `[ADR-ZZZZ](./ZZZZ-slug.md)`)*

## Context
<2–4 lines: what problem or constraint forced a decision?>

## Decision
<Concrete rule or pattern chosen — verifiable and unambiguous.>

## Consequences
- **Trade-offs / Costs:** <what we accept>
- **Guardrails:** <test, lint, or convention that enforces this, if any>
```

## 4. `INDEX.md` Format

```markdown
# Architecture Decision Records

> Agents: consult **Active** ADRs only when relevant to your task. Never follow **Historical** entries.

## Active (`Accepted`)
| ID | Decision | Scope | Date |
| :--- | :--- | :--- | :--- |
| [ADR-0001](./0001-example.md) | Short title | `api` | 2026-01-01 |

## Historical (`Superseded` / `Deprecated`)
| ID | Decision | Status | Replaced by |
| :--- | :--- | :--- | :--- |
```
