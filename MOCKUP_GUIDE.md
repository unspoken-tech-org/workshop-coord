# Receita de Mockups HTML (`flutter-workshop-front`)

Guia operacional para o Orquestrador gerar mockups HTML interativos (`html_preview` / `html_render`) com **≥90% de fidelidade visual** ao app real **Eletroluk** na Fase 1 do PRD (e capturar prints reais na Fase 3).

Kit CSS/HTML copiável: [templates/ws-mockup-kit.html](./templates/ws-mockup-kit.html).
Validação automática de drift de tokens: `bash workshop-coord/scripts/check-mockup-tokens.sh`.

---

## 1. Baseline visual real + pré-leitura obrigatória (antes de escrever HTML)

**Branch de referência:** usar sempre a **branch base vigente** (`origin/feature/<module-slug>` se o Module já tiver branch; senão `origin/main`). Nunca assumir `main` se a tela já evoluiu na `feature/**`.

### Passo A — Capturar o PNG real do app ("Antes" ou tela-irmã)
Para **UI alterada** (e recomendado para tela-irmã), ver a tela real renderizada evita errar proporções, densidade e hierarquia:

1. **Caminho principal (offline, ~1s, zero sujeira no Git):** escrever um teste temporário no diretório `scratch/` da conversa importando `test/support/baseline_capture.dart` (`loadRealFlutterFonts`, `withTestRoboto`, `configureBaselineViewport`, `captureBaselinePng`) + os `fakes/` e `fixtures/` de `test/support/`, e rodar:
   ```bash
   FLUTTER_ROOT=$(dirname "$(dirname "$(readlink -f "$(which flutter)")")")
   cd flutter-workshop-front && flutter test --no-pub \
     --dart-define=FLUTTER_ROOT="$FLUTTER_ROOT" \
     --dart-define=BASELINE_OUT="<scratch-dir>" \
     "<scratch-dir>/capture_baseline_test.dart"
   ```
   - Capturar em **Desktop (`Size(1280, 900)`)** e **Mobile (`Size(390, 844)`)** usando `theme: withTestRoboto(WsTheme.light())`.
   - **Abrir os PNGs com `read_file`** antes de escrever o HTML e usar como referência visual direta.
2. **Fallback:** se já houver print da tela real (ou app rodando), usar o print; se a tela for muito acoplada e não compensar montar harness, seguir direto para o Passo B.

### Passo B — Pré-leitura de código na branch alvo
1. **Evolução de tela/widget existente:** ler o arquivo real na branch alvo para copiar estrutura, textos, proporções e nomes exatos dos ícones (`Icons.*`).
2. **Tela nova:** ler **1 tela-irmã do mesmo arquétipo** na branch alvo:
   - *Listagem / busca:* `lib/pages/customers/all_customers/all_customers_page.dart` + `customer_list_card.dart`
   - *Detalhe:* `lib/pages/service_orders/details/service_order_details_page.dart` + `widgets/order_payments_card.dart`
   - *Formulário / cadastro:* `lib/pages/devices/device_register/` ou `lib/pages/settings/`
   - *Modal / confirmação:* `lib/widgets/design_system/ws_dialog.dart` + `add_payment_dialog.dart`
3. **Componentes reais ativos (consultar além de `ws_theme.dart` e `lib/widgets/design_system/`):**
   - `lib/widgets/core/ws_scaffold.dart` (shell Desktop/Mobile — breakpoint real `constraints.maxWidth < 800`)
   - `lib/widgets/ws_search_bar_widget.dart` (barra de busca pílula)
   - `lib/widgets/shimmer_container.dart` (loading/skeleton real)
   - `lib/widgets/hoverable_card.dart` (cards interativos)
   - `lib/widgets/service_order/` (`order_status_stripe_card.dart`, `payment_visuals.dart`, `contact_visuals.dart`, `status_selector.dart`)
   - `lib/widgets/form_fields/` (`ws_dropdown_form_field.dart`, `searchable_dropdown_form_field.dart`, `custom_text_field.dart`, `switch_form_field.dart`)
   - **Ignorar legado (não copiar):** `rounded_filter_bar.dart`, `ws_table/`, `custom_dropdown_button_form_field.dart`, `lib/widgets/shared/`.

---

## 2. Regras duras de fidelidade

1. **Fontes e ícones via Google Fonts CDN (1:1 com o Flutter):**
   ```html
   <link href="https://fonts.googleapis.com/css2?family=Roboto:wght@400;500;600;700&display=swap" rel="stylesheet">
   <link href="https://fonts.googleapis.com/icon?family=Material+Icons|Material+Icons+Outlined|Material+Icons+Round" rel="stylesheet">
   ```
   - Mapeamento exato: `Icons.foo` → `<span class="mi">foo</span>`, `Icons.foo_outlined` → `<span class="mio">foo</span>`, `Icons.foo_rounded` → `<span class="mir">foo</span>`.
   - **Nunca usar emojis** como ícones de UI.
   - **Usar `Material Icons` clássica (não `Material Symbols`)** — em `Material Icons`, glifos como `pix` renderizam o símbolo oficial igual ao Flutter (em `Material Symbols`, `pix` vira texto `"PIX"`).
2. **Envolver o mockup no shell real (`WsScaffold`) e tema claro (`WsTheme.light`):**
   - Manter `html, body { background: transparent; }` e colocar o app dentro de `.ws-app` (`background: #F8FAFC; border: 1px solid #E5E7EB; border-radius: 12px`).
   - **Breakpoint real do `WsScaffold`:** `width < 800px` → Mobile (`AppBar` branca + `NavigationBar` inferior); `width >= 800px` → Desktop (sidebar branca à esquerda).
   - **Telas largas em Desktop (`728px` no `html_render`):** para listagens simples, usar sidebar compacta (`196px`) ou recolhida (`68px`) + `_DesktopBackStrip`; para **layouts multi-coluna largos** (ex.: detalhe de OS com 2 colunas, grids densos), envolver `.ws-app` em `.ws-desktop-scale` (canvas real `1120px` escalado proporcionalmente para `728px`) para não achatar o Desktop em formato tablet. Manter Mobile (`375–390px`) em escala 1:1.
3. **Geometria real do `WsTheme`:**
   - **Todos os botões** (`FilledButton`, `OutlinedButton`, `TextButton`): pílula (`border-radius: 999px`), `font-weight: 700`, `white-space: nowrap`.
   - **`WsCard`:** branco `#FFFFFF`, **sem sombra (`elevation: 0`)**, `1px solid #E5E7EB`, `border-radius: 12px`, `padding: 16px`.
   - **`WsSearchBarWidget`:** cápsula `999px` com sombra sutil (`0 2px 8px rgba(0,0,0,0.04)`) e ícone `search` (`mir`).
   - **`WsDialog`:** branco, `radius 12px`, **sem divisores**, header com `CircleAvatar(40px)` no tom semântico, `WsDialogCallout` (`#F8FAFC`, borda `#E5E7EB`, `radius 12px`) e rodapé com `OutlinedButton` + `FilledButton` pílula à direita.
   - **Valores monetários e botões:** usar `white-space: nowrap` (espelhando `FittedBox` do Flutter).
4. **Interatividade mínima útil:**
   - Barra de alternância discreta fora de `.ws-app` para trocar **Desktop / Mobile** e os **estados** previstos no PRD (populado, vazio, loading/shimmer, erro/validação).
   - **Para evolução de tela existente (obrigatório):** incluir toggle **`Atual (main/feature)` ↔ `Proposto`** (classe `.ws-diff-badge` opcional para destacar o delta) para o usuário aprovar exatamente o que muda sem redesenhar o resto.
5. **Reutilização vs componente novo:** sinalizar no PRD se algum bloco não existe nos componentes ativos (decisão de `human-gate` antes de codar).

---

## 3. Validação obrigatória antes do `html_render`

1. Salvar o HTML no diretório `scratch/` da conversa (nunca dentro dos repositórios Git).
2. Rodar `html_preview` em **Desktop (`width: 728`)** e, quando relevante, **Mobile (`width: 390`)**.
3. **Abrir os PNGs retornados com `read_file`** (e comparar com o PNG de *baseline* do Passo A, quando existir) para inspecionar visualmente:
   - ícones Material carregaram (nenhum texto cru ou emoji);
   - proporções, ordem de blocos e cores batem com o app real;
   - nenhum botão ou valor monetário quebrou em 2 linhas indevidamente;
   - altura (`contentHeight`) encaixa sem corte ou espaço morto excessivo.
4. Só então chamar `html_render` usando `height` baseado no `contentHeight` validado.
