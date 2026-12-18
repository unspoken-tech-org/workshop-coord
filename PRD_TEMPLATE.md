# PRD — <Feature / Initiative Title>

> **Discovery & Defaults (before drafting):** inspect `origin/main` first. Apply the **Project Defaults** below automatically (only ask in **1 numbered round** about genuine open product/UX decisions, with a recommended option on each). Target size: **<= 180 lines** — if request/response JSON or SQL schemas exceed ~30 lines, place them in a companion `contract.md` in the same folder (`workshop-coord/prds/<module-slug>/`).

- **Plane Module:** `<module-name>` *(or `Standalone`)*
- **Canonical path:** `workshop-coord/prds/<module-slug>/PRD.md` *(mirrored as summary + link in Plane Page)*
- **Affected repositories:** `workshop_rest_api`, `flutter-workshop-front` *(adjust as needed)*
- **Project Defaults (override only if different):**
  - *Execution mode:* `Module` (`feature/<slug>`) for 3+ items or cross-repo; `Standalone` (direct PR to `main`) for 1–2 items in 1 repo
  - *Target platforms:* `API only` (backend-only) | `Desktop + Mobile` (when touching `flutter-workshop-front`)
  - *Autonomy / Gates:* `Auto through sub-PRs + wave visual check (pause on human-gate only)`
  - *Compatibility:* API deploys first, additive contracts, Spectral-compliant routes
- **Status:** Draft | In Review | Approved
- **Baseline versions:** *(paste the output of `bash workshop-coord/scripts/prd-baseline.sh` — latest tag, commits ahead of it, and the full `origin/main` HEAD SHA the PRD was drafted on, for API and Front; add other affected repos as arguments. Never derive it from the local `main`. Refresh it when the PRD is revalidated before the Work Item breakdown.)*

---

## 1. Goal and Context
> What problem are we solving and why now? (2–5 lines)

## 2. Business Rules, Contracts, and Edge Cases
> Endpoints, payloads, states, validations, and permission rules. When API and Frontend run **in parallel within the same wave** on a new contract, pin the **exact request/response JSON and HTTP error codes** here (or in `contract.md` if >30 lines).
> - **New routes:** check each path against `workshop_rest_api/.spectral.yaml` before approval (plural first segment, kebab-case, no verbs). CI rejects the rest, and the exception list is for legacy routes only.
> - **Database / Migration & Compatibility checklist:**
>   - Flyway migration required? `yes / no`
>   - Existing production data impact (backfill / defaults / nullability)? `none / describe`
>   - Backwards-compatible with Frontend `n-1` (API deploys first)? `yes / expand-contract plan`
> - **Invariants / Do not break:** `<1–3 bullets of existing domain/API behaviors that must stay untouched>`
>
> ### Edge Cases & Permissions
> | Scenario | Expected Behavior | HTTP Code / UI Feedback |
> | :--- | :--- | :--- |
> | `<e.g., unauthorized role / concurrent edit / empty list>` | `<exact rule>` | `<403 / 409 / inline message>` |

## 3. UI / Layout and Visual Flow *(required if there is any visual change in `flutter-workshop-front`)*
> For a **new screen/modal** or **evolution of an existing screen/widget** (changed hierarchy, added section/card/filter/action/state, or altered flow), the Orchestrator follows [MOCKUP_GUIDE.md](./MOCKUP_GUIDE.md) and [templates/ws-mockup-kit.html](./templates/ws-mockup-kit.html) against the **current base branch** (`origin/feature/<module-slug>` if it exists, otherwise `origin/main`) — capturing a real baseline PNG via `flutter test` first when applicable — to present an **HTML mockup (Desktop + Mobile)** via `html_render` (with a `Current ↔ Proposed` toggle for evolutions) for approval before publishing the PRD. Save the **approved** mockup HTML at `workshop-coord/prds/<module-slug>/mockup.html` for Thread 2 / frontend subagents (delete it upon Module close). **Mockup exemption** applies only to targeted tweaks that do not change hierarchy or flow (e.g., copy, validation, or 1 simple field in an existing form), citing the reference screen/component.
> - **Visual change type:** `New screen/modal` | `Existing screen evolution` | `Targeted tweak (mockup exempt)`
> - **Existing app reference (target branch):** `<screen/widget being evolved or sibling screen of the same archetype on origin/feature/<slug> or origin/main>`
> - **Visual delta *(required for evolutions)*:**
>   - *Unchanged:* `<blocks/sections that must not be redesigned>`
>   - *Changed / added:* `<only the approved visual diff>`
> - **Reused real components:** `<WsPageHeader, WsCard, WsDialog, WsSearchBarWidget, ShimmerContainer, HoverableCard, widgets/service_order/*, widgets/form_fields/*>`
> - **New DS components (if any):** `<visual pattern not yet in the codebase — state whether it goes into lib/widgets/design_system/ or stays local; or "none">`
> - **Hierarchy and containers:** `<header, filters, body, primary/secondary action placement; new page vs dialog/drawer/bottom sheet>`
> - **Desktop vs Mobile:** `<what collapses, reflows, or turns into a menu/sheet; WsScaffold breakpoint = 800px>`
> - **Visual states:** `<empty state, loading (shimmer/spinner), and error>`

## 4. Out of Scope
> What will explicitly **not** be built in this Module.

## 5. Global Acceptance Criteria
- [ ] Verifiable criterion 1
- [ ] Verifiable criterion 2
- [ ] New E2E flows required: `<list critical new flows or "none">`
- [ ] QA deploy smoke and local manual validation approved (`human-gate`)

*(Do **not** duplicate the Work Item / Wave breakdown here — it lives exclusively in Plane Work Items + Relations.)*

## 6. Decision Log
| Date / Phase | Decision | Rationale |
| :--- | :--- | :--- |
| `<YYYY-MM-DD / Spec>` | `<approved decision>` | `<1-line reason>` |
