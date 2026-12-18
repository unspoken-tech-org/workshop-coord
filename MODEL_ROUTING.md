# Model Routing by Difficulty

Mapping used by the **Orchestrator Agent** when delegating Work Items based on the **Estimate** field in Plane (`WORKS`).

| Difficulty (`Estimate`) | Harness / Provider | Model | Effort / Thinking | Plane Label | Notes |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **`Easy`** | `pi` | `opencode-go/deepseek-v4.1-flash` | `thinking: low` | `pi:deepseek-v4.1` | Mechanical tasks, simple CRUD, targeted tweaks (<150 lines, no auth/Flyway/contract/state) |
| **`Medium`** | `pi` | `opencode-go/deepseek-v4.1-flash` | `thinking: high` | `pi:deepseek-v4.1` | Standard features, UI with layout pinned in brief, integrations, tests (higher thinking avoids review rework) |
| **`Hard` (bounded scope)** | `claude-code` | `opus 5.5` | `effort: low` | `claude-code:opus-5.5` | Concurrency, async state, widget lifecycles, complex UI/rules with decisions pinned in brief |
| **`Hard` (architectural / Tier 2 review / escalation)** | `claude-code` | `opus 5.5` | `effort: medium` | `claude-code:opus-5.5` | Open architectural decisions, cross-cutting refactors, destructive migrations, Tier 2 wave review, or escalation after 2 review rounds |
| **Plane access** | CLI (`scripts/plane.sh`) or subagent (`claude-code` / `pi`) | `haiku 5.5` / `opencode-go/deepseek-v4.1-flash` | `thinking: low` (`pi`) | — | Prefer `bash workshop-coord/scripts/plane.sh` for routine reads/transitions/labels/comments; use subagent only for long PRD Pages or bulk creation |
| **Orchestration** | `antigravity` | `gemini-4-neon` | — | `antigravity:gemini-4-neon` | Coordination, documentation, Plane decisions, and **trivial review fixes (<20 lines)**; delegates all other Work Items/Spikes by `Estimate` |

## Usage Rules

- Consult this table before delegating subagents and assemble the brief per [DELEGATION_BRIEF.md](./DELEGATION_BRIEF.md).
- **Classify as `Hard`** (or split into smaller bounded items) changes involving concurrency/async state, widget lifecycles, navigation, global state, or destructive migrations. Route bounded `Hard` items directly to `claude-code` (`opus 5.5`, `effort: low`) and open/cross-cutting `Hard` items to `claude-code` (`opus 5.5`, `effort: medium`) instead of forcing `pi` into multi-round review loops.
- `pi` models execute decisions already made in the brief; never delegate open architecture or layout/UX choices to them.
- **Tiered wave review (by risk, not uniform):**
  - **Tier 0 (`Easy`, `<150` diff lines, no auth/Flyway/contract/async-state):** green CI + ArchUnit/`architecture_test` + quick diff sanity check by the Orchestrator → merge directly into `feature/<module-slug>` (no Opus review needed).
  - **Tier 1 (`Medium`):** `claude-code` / `opus 5.5` (`effort: low`) focused on regression, axioms, and contracts; do not re-run full test suites when only 1 PR is in the repo and CI is green.
  - **Tier 2 (`Hard`, auth, concurrency, Flyway, or cross-repo contract):** `claude-code` / `opus 5.5` (`effort: medium`) in a temporary integrated worktree built with `scripts/wave-integrate.sh` (see [DELEGATION_BRIEF.md](./DELEGATION_BRIEF.md) §3).
- **Mandatory delegation (with trivial-fix exception):** the Orchestrator Agent delegates all Work Items and Spikes by `Estimate`. **Exception:** trivial wave-review findings (`<20` lines: copy, import, rename, small test tweak) may be fixed directly by the Orchestrator without spawning a new delegate round.
- **Plane access:** prefer the deterministic CLI `bash workshop-coord/scripts/plane.sh` for single-item reads, `list-ready`, `start`, `set-state`, `add-label`, and `comment` (zero subagent cold start, lean output). Never call the raw Plane MCP directly from the Orchestrator; when MCP is needed (long PRD Pages, bulk Work Item/Module creation, or exploratory queries), delegate in batch to a Plane subagent (`haiku 5.5` or `pi` `thinking: low`).
  - **Subagent reads:** state the question, known IDs, and exact fields to return.
  - **Subagent writes:** list each target (`WORKS-<id>` **and** title) and final text ready to paste; the subagent verifies target before writing, changes nothing else, and reports IDs/failures.
- **Review fixes:** structural findings on `Easy`/`Medium` items return to `pi` (`opencode-go/deepseek-v4.1-flash`, `thinking: high`, max 2 rounds before escalating to `claude-code` / `opus 5.5`). Trivial findings (`<20` lines) are fixed directly by the Orchestrator.
- If a listed model is unavailable or out of quota, notify the user before switching.
- For standalone **code / security reviews** (outside a wave), use `claude-code` / `opus 5.5` (`effort: medium`).
- **Plane tracking:** subagents include an `## Agent Metadata` block (`Agent: <harness>:<model>` and `Summary: <1-line>`) in the PR body so `plane-close-on-merge.yml` automatically applies the label (creating it if missing), posts the execution summary, and moves the item to `Done` on merge into `feature/**`. For standalone PRs into `main` or manual updates, use `scripts/plane.sh add-label` / `comment`. Naming format: lowercase `<harness>:<model>` without internal date/build suffixes (e.g., `claude-code:haiku-5.5`, `pi:deepseek-v4.1`).

## Manual Delegation Aliases

When the user explicitly requests a shorthand alias (e.g., `"delegue o claude médio"`, `"manda um pi baixo"`, `"usa antigravity alto"`), override the `Estimate` table above with the matching row while keeping all other delegation, worktree, and Plane tracking rules intact.

| Alias | Harness / Provider | Model | Effort / Thinking | Plane Label |
| :--- | :--- | :--- | :--- | :--- |
| **`pi baixo`** | `pi` | `opencode-go/deepseek-v4.1-flash` | `thinking: low` | `pi:deepseek-v4.1` |
| **`pi médio`** | `pi` | `opencode-go/deepseek-v4.1-flash` | `thinking: high` | `pi:deepseek-v4.1` |
| **`pi alto`** | `pi` | `opencode-go/deepseek-v4.1-flash` | `thinking: max` | `pi:deepseek-v4.1` |
| **`claude baixo`** | `claude-code` | `haiku 5.5` | default | `claude-code:haiku-5.5` |
| **`claude médio`** | `claude-code` | `opus 5.5` | `effort: low` | `claude-code:opus-5.5` |
| **`claude alto`** | `claude-code` | `opus 5.5` | `effort: medium` | `claude-code:opus-5.5` |
| **`antigravity baixo`** | `antigravity` | `gemini-4-hydrogen` | `effort: low` | `antigravity:gemini-4-hydrogen` |
| **`antigravity médio`** | `antigravity` | `gemini-4-neon` | `effort: low` | `antigravity:gemini-4-neon` |
| **`antigravity alto`** | `antigravity` | `gemini-4-neon` | `effort: medium` | `antigravity:gemini-4-neon` |
