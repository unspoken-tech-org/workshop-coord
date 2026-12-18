# PRD — <Feature / Initiative Title>

> **Phase 0 (before drafting):** run **1 single round of closed questions** with the user to lock down Execution Mode, Platforms, Autonomy/Gates, and any open product/UX decisions before writing the PRD or generating HTML mockups.

- **Plane Module:** `<module-name>` *(or `Standalone`)*
- **Execution mode:** `Module` (`feature/<slug>`) | `Standalone` (direct PR to `main`)
- **Affected repositories:** `workshop_rest_api`, `flutter-workshop-front` *(adjust as needed)*
- **Target platforms:** `API only` | `Desktop` | `Mobile` | `Desktop + Mobile`
- **Autonomy / Gates:** `Auto through sub-PRs + wave visual check (pause on human-gate only)` | `Pause between waves` *(explicitly state what runs autonomously)*
- **Status:** Draft | In Review | Approved
- **Baseline versions:** *(paste the output of `bash workshop-coord/scripts/prd-baseline.sh` — latest tag, commits ahead of it, and the full `origin/main` HEAD SHA the PRD was drafted on, for API and Front; add other affected repos as arguments. Never derive it from the local `main`. Refresh it when the PRD is revalidated before the Work Item breakdown.)*

---

## 1. Goal and Context
> What problem are we solving and why now? (2–5 lines)

## 2. Business Rules and Contracts
> Endpoints, payloads, states, validations, permission rules, database/Flyway impacts. When API and Frontend run **in parallel within the same wave** on a new contract, pin the **exact request/response JSON and HTTP error codes** here.
> - **New routes:** check each path against `workshop_rest_api/.spectral.yaml` before approval (plural first segment, kebab-case, no verbs). CI rejects the rest, and the exception list is for legacy routes only.
> - **API → Frontend compatibility:** API always deploys first; keep contracts **additive** and compatible with the Frontend 1 version behind. If an incompatible change is required, specify the *expand/contract* plan (with a separate *expand* Work Item).

## 3. UI / Layout and Visual Flow *(required if there is any visual change in `flutter-workshop-front`)*
> For a **new screen/modal** or **evolution of an existing screen/widget** (changed hierarchy, added section/card/filter/action/state, or altered flow), the Orchestrator follows [MOCKUP_GUIDE.md](./MOCKUP_GUIDE.md) and [templates/ws-mockup-kit.html](./templates/ws-mockup-kit.html) against the **current base branch** (`origin/feature/<module-slug>` if it exists, otherwise `origin/main`) — capturing a real baseline PNG via `flutter test` first when applicable — to present an **HTML mockup (Desktop + Mobile)** via `html_render` (with a `Current ↔ Proposed` toggle for evolutions) for approval before publishing the PRD. **Mockup exemption** applies only to targeted tweaks that do not change hierarchy or flow (e.g., copy, validation, or 1 simple field in an existing form), citing the reference screen/component.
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
