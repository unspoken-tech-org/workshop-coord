# Receita de Mockups HTML (`flutter-workshop-front`)

Guia operacional para o Orquestrador gerar mockups HTML interativos (`html_preview` / `html_render`) com **≥90% de fidelidade visual** ao app real **Eletroluk** na Fase 1 do PRD.

Kit CSS/HTML copiável: [templates/ws-mockup-kit.html](./templates/ws-mockup-kit.html).

---

## 1. Pré-leitura obrigatória (antes de escrever HTML)

1. **Se for evolução de tela/widget existente:** ler o arquivo real na `main` de `flutter-workshop-front` para copiar estrutura, textos, proporções e nomes exatos dos ícones (`Icons.*`).
2. **Se for tela nova:** escolher **1 tela-irmã do mesmo arquétipo** na `main` como referência de composição:
   - *Listagem / busca:* `lib/pages/customers/all_customers/all_customers_page.dart` + `customer_list_card.dart`
   - *Detalhe:* `lib/pages/service_orders/details/service_order_details_page.dart` + `widgets/order_payments_card.dart`
   - *Formulário / cadastro:* `lib/pages/devices/device_register/` ou `lib/pages/settings/`
   - *Modal / confirmação:* `lib/widgets/design_system/ws_dialog.dart` + `add_payment_dialog.dart`
3. Conferir [ws_theme.dart](../flutter-workshop-front/lib/core/design/ws_theme.dart) e `lib/widgets/design_system/` sempre que houver dúvida de token ou componente.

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
   - Manter `html, body { background: transparent; }` (regra do `html_render`) e colocar o app dentro de `.ws-app` (`background: #F8FAFC; border: 1px solid #E5E7EB; border-radius: 12px`) para preservar o tema claro mesmo com o T3 Code em dark mode.
   - **Listagens / Home (`728px`):** usar sidebar expandida compacta (`196px`) com badge `34×34` `#3F51B5` + `build` (`mir`) + `Eletroluk`, destinos (`Início`, `Ordens de Serviço`, `Clientes`) e rodapé `Oficina / Sistema e conta`.
   - **Detalhes / Modais densos (`728px`):** usar sidebar recolhida (`68px`) + `_DesktopBackStrip` (`← Voltar / Pai > Atual`) para liberar largura útil.
   - **Mobile (toggle `mobile` ou `@media (max-width: 560px)`):** alternar para `AppBar` branca (`Eletroluk` + `settings`) e `NavigationBar` M3 inferior com indicador pílula `#EEF2FF`.
3. **Geometria real do `WsTheme`:**
   - **Todos os botões** (`FilledButton`, `OutlinedButton`, `TextButton`): pílula (`border-radius: 999px`), `font-weight: 700`, `white-space: nowrap`.
   - **`WsCard`:** branco `#FFFFFF`, **sem sombra (`elevation: 0`)**, `1px solid #E5E7EB`, `border-radius: 12px`, `padding: 16px`.
   - **`WsSearchBarWidget`:** cápsula `999px` com sombra sutil (`0 2px 8px rgba(0,0,0,0.04)`) e ícone `search` (`mir`).
   - **`WsDialog`:** branco, `radius 12px`, **sem divisores**, header com `CircleAvatar(40px)` no tom semântico (`primary`/`success`/`warning`/`danger`), `WsDialogCallout` (`#F8FAFC`, borda `#E5E7EB`, `radius 12px`) e rodapé com `OutlinedButton` + `FilledButton` pílula à direita.
   - **Valores monetários e botões:** usar `white-space: nowrap` (espelhando `FittedBox` do Flutter) para evitar quebras feias em 2 linhas.
4. **Interatividade mínima útil:** incluir barra de alternância discreta fora de `.ws-app` para trocar **Desktop / Mobile** e os **estados** previstos no PRD (populado, vazio, loading, erro/validação).
5. **Reutilização vs componente novo:** sinalizar no PRD se algum bloco não existe em `lib/widgets/design_system/` (decisão de `human-gate` antes de codar).

---

## 3. Validação obrigatória antes do `html_render`

1. Salvar o HTML no diretório `scratch/` da conversa (nunca dentro dos repositórios Git).
2. Rodar `html_preview` em **Desktop (`width: 728`)** e, quando relevante, **Mobile (`width: 390`)**.
3. **Abrir os PNGs retornados com `read_file`** para inspecionar visualmente:
   - ícones Material carregaram (nenhum texto cru tipo `account_balance_wallet` ou emoji);
   - nenhum botão ou valor monetário quebrou em 2 linhas indevidamente;
   - altura (`contentHeight`) encaixa sem corte ou espaço morto excessivo.
4. Só então chamar `html_render` usando `height` baseado no `contentHeight` validado.
