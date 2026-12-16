# Model Routing by Difficulty

Mapping used by the **Orchestrator Agent** when delegating Work Items based on the **Estimate** field in Plane (`WORKS`).

| Difficulty (`Estimate`) | Harness / Provider | Model | Effort / Thinking | Plane Label | Notes |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **`Easy`** | `pi` | `deepseek v4.1 flash 1017` | `thinking: high` | `pi:deepseek-v4.1` | Mechanical tasks, simple CRUD, targeted tweaks |
| **`Medium`** | `pi` | `deepseek v4.1 flash 1017` | `thinking: max` | `pi:deepseek-v4.1` | Standard features, UI with layout pinned in brief, integrations, tests |
| **`Hard` (bounded scope)** | `pi` | `deepseek v4.1 flash 1017` | `thinking: max` | `pi:deepseek-v4.1` | Concurrency, async state, and complex rules when the brief pins all decisions and acceptance scenarios (always followed by `Hard` wave review) |
| **`Hard` (architectural / review / escalation)** | `claude-code` | `opus 5.5` | `effort: medium` | `claude-code:opus-5.5` | **Mandatory wave review**, open architectural decisions, cross-cutting refactors, destructive migrations, or escalation after 2 review rounds |
| **Plane access** | `claude-code` or `pi` | `haiku 5.5` or `deepseek v4.1 flash 1017` | `thinking: high` (`pi`) | — | Every Plane read and write (Pages, Modules, Work Items, comments, labels, relations) |
| **Orchestration** | `antigravity` | `gemini-4-neon` | — | `antigravity:gemini-4-neon` | Coordination, documentation, and deciding Plane updates only — **executes Work Items/Spikes only when explicitly requested by the user**; otherwise delegates everything by `Estimate` |

## Usage Rules

- Consult this table before delegating subagents and assemble the brief per [DELEGATION_BRIEF.md](./DELEGATION_BRIEF.md).
- **Classify as `Hard`** (or split into smaller bounded items) changes involving concurrency/async state, widget lifecycles, navigation, or global state. When the brief pins all decisions and acceptance scenarios, delegate to `pi` (`deepseek v4.1 flash 1017`, `thinking: max`); when open architectural choices, cross-cutting impact, or destructive migrations exist, delegate directly to `claude-code` (`opus 5.5`, `effort: medium`).
- `pi` models execute decisions already made in the brief; never delegate open architecture or layout/UX choices to them.
- **Mandatory wave review (`claude-code` / `opus 5.5`):** all sub-PRs in a wave (`Easy`, `Medium`, and `Hard`) are reviewed in batch by `claude-code` / `opus 5.5` (`effort: medium`) in a temporary integrated worktree based on `feature/<module-slug>` before merging into `feature/<module-slug>` and before `Human Gate / Review` (see [DELEGATION_BRIEF.md](./DELEGATION_BRIEF.md)).
- **Mandatory delegation:** the Orchestrator Agent **does not execute** Work Items (including Spikes) unless the user explicitly asks; it delegates all technical execution/research by `Estimate` and owns coordination, documentation, and the content of Plane updates.
- **Plane access always goes through a subagent:** MCP responses are large, so the Orchestrator never calls the Plane MCP itself, not even for one item or to look up an ID. Use either model in the **Plane access** row; it calls the MCP directly and does not delegate further. **Batch by wave** (e.g., close completed wave items and move the next wave to `In Progress` in a single subagent call) instead of spawning one subagent per item.
  - **Reads:** the brief states the question, the IDs already known, and the exact fields to return (IDs, states, and literal text for contracts and acceptance criteria).
  - **Writes:** the Orchestrator decides and the subagent applies. The brief lists each change with its target (`WORKS-<id>` **and** item title, so the subagent verifies the target before writing) and the final text ready to paste; the subagent changes nothing else, never deletes unless the brief says so, reads each change back, and reports IDs and failures. If the current state or title differs from the brief, it stops and reports. Human gates still need the user's approval before delegating.
- **Review fixes:** fixes for wave-review findings on `Easy`, `Medium`, and `Hard` (bounded) items also stay on `pi` (`deepseek v4.1 flash 1017`, up to 2 rounds before escalating to `claude-code` / `opus 5.5`).
- If a listed model is unavailable or out of quota, notify the user before switching.
- For standalone **code / security reviews** (outside a wave), also use `Hard` (`claude-code` / `opus 5.5`, `effort: medium`).
- **Plane tracking:** apply the `<harness>:<model>` label of the primary executing agent on the Work Item and post a standardized execution comment (see [PLANE_WORKFLOW.md](./PLANE_WORKFLOW.md)). If the harness/model used does not yet have a label in Plane (including when the user picks a model outside this table), **create the label immediately without asking** (the ask-before-creating rule applies to Work Items, not labels) and apply it. Naming format: lowercase `<harness>:<model>` without internal date/build suffixes (e.g., `claude-code:haiku-5.5`, `pi:deepseek-v4.1`). Never leave a Work Item without a model label.

## Manual Delegation Aliases

When the user explicitly requests a shorthand alias (e.g., `"delegue o claude médio"`, `"manda um pi baixo"`, `"usa antigravity alto"`), override the `Estimate` table above with the matching row while keeping all other delegation, worktree, and Plane tracking rules intact.

| Alias | Harness / Provider | Model | Effort / Thinking | Plane Label |
| :--- | :--- | :--- | :--- | :--- |
| **`pi baixo`** | `pi` | `deepseek v4.1 flash 1017` | `thinking: low` | `pi:deepseek-v4.1` |
| **`pi médio`** | `pi` | `deepseek v4.1 flash 1017` | `thinking: high` | `pi:deepseek-v4.1` |
| **`pi alto`** | `pi` | `deepseek v4.1 flash 1017` | `thinking: max` | `pi:deepseek-v4.1` |
| **`claude baixo`** | `claude-code` | `haiku 5.5` | default | `claude-code:haiku-5.5` |
| **`claude médio`** | `claude-code` | `opus 5.5` | `effort: low` | `claude-code:opus-5.5` |
| **`claude alto`** | `claude-code` | `opus 5.5` | `effort: medium` | `claude-code:opus-5.5` |
| **`antigravity baixo`** | `antigravity` | `gemini-4-hydrogen` | `effort: low` | `antigravity:gemini-4-hydrogen` |
| **`antigravity médio`** | `antigravity` | `gemini-4-neon` | `effort: low` | `antigravity:gemini-4-neon` |
| **`antigravity alto`** | `antigravity` | `gemini-4-neon` | `effort: medium` | `antigravity:gemini-4-neon` |
