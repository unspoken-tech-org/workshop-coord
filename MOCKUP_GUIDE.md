# HTML Mockup Guide (`flutter-workshop-front`)

Operational guide for the Orchestrator to generate interactive HTML mockups (`html_preview` / `html_render`) with **≥90% visual fidelity** to the real **Eletroluk** app in PRD Phase 1 (and capture real screenshots in Phase 3).

Copyable CSS/HTML kit: [templates/ws-mockup-kit.html](./templates/ws-mockup-kit.html).
Automated token drift check: `bash workshop-coord/scripts/check-mockup-tokens.sh`.

---

## 1. Real Visual Baseline + Mandatory Pre-Reading (Before Writing HTML)

**Reference branch:** always use the **current base branch** (`origin/feature/<module-slug>` if the Module already has a branch; otherwise `origin/main`). Never assume `main` if the screen has already evolved on `feature/**`.

### Step A — Capture the Real App PNG ("Before" or Sibling Screen)
For **modified UI** (and recommended for sibling screens), viewing the real rendered screen prevents proportion, density, and hierarchy mistakes:

1. **Primary path (offline, ~2s, zero Git dirt):** first check if the screen is already registered in `flutter-workshop-front/test/visual/capture_runner_test.dart` (`./scripts/capture-screen.sh --list`) and run:
   ```bash
   cd flutter-workshop-front && ./scripts/capture-screen.sh <scenario> --viewports desktop,mobile,360 --out "<scratch-dir>"
   ```
   If the screen is not registered yet, either add it to `test/visual/capture_runner_test.dart` (when reusable) or write a temporary test in `<scratch-dir>` importing `test/support/baseline_capture.dart` (`loadRealFlutterFonts`, `withTestRoboto`, `configureBaselineViewport`, `captureBaselinePng`) + the `fakes/` and `fixtures/` in `test/support/`, and run:
   ```bash
   FLUTTER_ROOT=$(dirname "$(dirname "$(readlink -f "$(which flutter)")")")
   cd flutter-workshop-front && flutter test --no-pub \
     --dart-define=FLUTTER_ROOT="$FLUTTER_ROOT" \
     --dart-define=BASELINE_OUT="<scratch-dir>" \
     "<scratch-dir>/capture_baseline_test.dart"
   ```
   - Capture in **Desktop (`Size(1280, 900)`)** and **Mobile (`Size(390, 844)`)** (plus `360` when testing compact mobile) using `theme: withTestRoboto(WsTheme.light())`.
   - **Open the PNGs with `read_file`** before writing HTML and use them as direct visual reference.
2. **Fallback:** if a screenshot of the real screen already exists (or the app is running), use it; if the screen is too coupled to build a quick harness, proceed directly to Step B.

### Step B — Code Pre-Reading on the Target Branch
1. **Evolving an existing screen/widget:** read the real file on the target branch to copy structure, labels, proportions, and exact icon names (`Icons.*`).
2. **New screen:** read **1 sibling screen of the same archetype** on the target branch:
   - *List / search:* `lib/pages/customers/all_customers/all_customers_page.dart` + `customer_list_card.dart`
   - *Detail:* `lib/pages/service_orders/details/service_order_details_page.dart` + `widgets/order_payments_card.dart`
   - *Form / registration:* `lib/pages/devices/device_register/` or `lib/pages/settings/`
   - *Modal / confirmation:* `lib/widgets/design_system/ws_dialog.dart` + `add_payment_dialog.dart`
3. **Active real components (consult in addition to `ws_theme.dart` and `lib/widgets/design_system/`):**
   - `lib/widgets/core/ws_scaffold.dart` (Desktop/Mobile shell — real breakpoint `constraints.maxWidth < 800`)
   - `lib/widgets/ws_search_bar_widget.dart` (pill search bar)
   - `lib/widgets/shimmer_container.dart` (real loading/skeleton)
   - `lib/widgets/hoverable_card.dart` (interactive cards)
   - `lib/widgets/service_order/` (`order_status_stripe_card.dart`, `payment_visuals.dart`, `contact_visuals.dart`, `status_selector.dart`)
   - `lib/widgets/form_fields/` (`ws_dropdown_form_field.dart`, `searchable_dropdown_form_field.dart`, `custom_text_field.dart`, `switch_form_field.dart`)
   - **Ignore legacy (do not copy):** `ws_table/`, `custom_dropdown_button_form_field.dart`, `lib/widgets/shared/`.

---

## 2. Hard Fidelity Rules

1. **Fonts and icons via Google Fonts CDN (1:1 with Flutter):**
   ```html
   <link href="https://fonts.googleapis.com/css2?family=Roboto:wght@400;500;600;700&display=swap" rel="stylesheet">
   <link href="https://fonts.googleapis.com/icon?family=Material+Icons|Material+Icons+Outlined|Material+Icons+Round" rel="stylesheet">
   ```
   - Exact mapping: `Icons.foo` → `<span class="mi">foo</span>`, `Icons.foo_outlined` → `<span class="mio">foo</span>`, `Icons.foo_rounded` → `<span class="mir">foo</span>`.
   - **Never use emojis** as UI icons.
   - **Use classic `Material Icons` (not `Material Symbols`)** — in `Material Icons`, glyphs like `pix` render the official symbol matching Flutter (in `Material Symbols`, `pix` renders literal text `"PIX"`).
2. **Wrap the mockup in the real shell (`WsScaffold`) and light theme (`WsTheme.light`):**
   - Keep `html, body { background: transparent; }` and place the app inside `.ws-app` (`background: #F6F8FA; border: 1px solid #E2E8F0; border-radius: 12px`).
   - **Real `WsScaffold` breakpoint:** `width < 800px` → Mobile (white `AppBar` + bottom `NavigationBar`); `width >= 800px` → Desktop (white left sidebar).
   - **Wide Desktop screens (`728px` in `html_render`):** for simple lists, use a compact (`196px`) or collapsed (`68px`) sidebar + `_DesktopBackStrip`; for **wide multi-column layouts** (e.g., 2-column Service Order detail, dense grids), wrap `.ws-app` in `.ws-desktop-scale-wrap` (real `1120px` canvas proportionally scaled to `728px`) so Desktop does not squash into tablet proportions. Keep Mobile (`375–390px`) at 1:1 scale.
3. **Real `WsTheme` geometry:**
   - **All buttons** (`FilledButton`, `OutlinedButton`, `TextButton`): pill (`border-radius: 999px`), `font-weight: 700`, `white-space: nowrap`.
   - **`WsCard`:** white `#FFFFFF`, **no shadow (`elevation: 0`)**, `1px solid #E2E8F0`, `border-radius: 12px`, `padding: 16px`.
   - **`WsSearchBarWidget`:** `999px` capsule with subtle shadow (`0 2px 8px rgba(0,0,0,0.04)`) and `search` (`mir`) icon.
   - **`WsDialog`:** white, `radius 12px`, **no dividers**, header with `CircleAvatar(40px)` in semantic tint, `WsDialogCallout` (`#F6F8FA`, `#E2E8F0` border, `radius 12px`), and footer with right-aligned pill `OutlinedButton` + `FilledButton`.
   - **Currency amounts and buttons:** use `white-space: nowrap` (mirroring Flutter's `FittedBox`).
4. **Minimal useful interactivity:**
   - Subtle switcher bar outside `.ws-app` to toggle **Desktop / Mobile** and the **states** defined in the PRD (populated, empty, loading/shimmer, error/validation).
   - **For evolving an existing screen (mandatory):** include a **`Current (main/feature)` ↔ `Proposed`** toggle (optional `.ws-diff-highlight` class to highlight the delta) so the user can approve the exact diff without redesigning surrounding sections.
   - **Platform scope on feedback:** when the user requests a visual adjustment without specifying Desktop vs. Mobile (e.g., "put it in an accordion"), confirm the target platform(s) in one sentence before updating the mockup.
5. **Reuse vs. new component:** call out in the PRD if any block does not exist in active components (`human-gate` decision before coding).

---

## 3. Mandatory Validation Before `html_render`

1. Draft and iterate the HTML in the conversation's `scratch/` directory. Once the user **approves** the mockup for a Module, copy the final HTML to `workshop-coord/prds/<module-slug>/mockup.html` so Thread 2 and frontend subagents can inspect the exact approved layout and copy; remove `mockup.html` upon Module closure.
2. Run `html_preview` at **Desktop (`width: 728`)** and, when relevant, **Mobile (`width: 390`)**.
3. **Open the returned PNGs with `read_file`** (and compare against the Step A baseline PNG when available) to visually verify:
   - Material icons loaded properly (no raw ligature text or emojis);
   - proportions, block ordering, and colors match the real app;
   - no button or currency value wraps onto 2 lines unintentionally;
   - height (`contentHeight`) fits without clipping or excessive dead space.
4. Only then call `html_render` using a `height` derived from the validated `contentHeight`.
