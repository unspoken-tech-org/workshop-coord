# PRD — <Título da Feature / Iniciativa>

- **Module no Plane:** `<nome-do-module>`
- **Repositórios afetados:** `workshop_rest_api`, `flutter-workshop-front` *(ajustar conforme necessário)*
- **Status:** Rascunho | Em revisão | Aprovado

---

## 1. Objetivo e Contexto
> Qual problema estamos resolvendo e por que agora? (2–5 linhas)

## 2. Regras de Negócio e Contratos
> Endpoints, payloads, estados, validações, regras de permissão, impactos em banco/Flyway. Quando API e Front forem rodar **em paralelo na mesma onda** sobre contrato novo, fixar aqui o **JSON exato de request/response e os códigos HTTP de erro**.
> - **Compatibilidade API → Front:** a API sempre sobe primeiro; manter contrato **aditivo** compatível com o Front 1 versão atrás. Se houver mudança incompatível, explicitar o plano de *expand/contract* (com Work Item de *expand* separado).

## 3. UI / Layout e Fluxo Visual *(obrigatória se houver mudança visual em `flutter-workshop-front`)*
> Para **tela/modal novo** ou **evolução de tela/widget existente** (mudou hierarquia, adicionou seção/card/filtro/ação/estado ou alterou fluxo), o Orquestrador segue [MOCKUP_GUIDE.md](./MOCKUP_GUIDE.md) e [templates/ws-mockup-kit.html](./templates/ws-mockup-kit.html) sobre a **branch base atual** (`origin/feature/<module-slug>` se existir, senão `origin/main`) — capturando antes o *baseline* PNG real via `flutter test` quando aplicável — para apresentar um **mockup HTML (Desktop + Mobile)** via `html_render` (com toggle `Atual ↔ Proposto` quando for evolução) para aprovação antes de publicar o PRD. **Dispensa de mockup** apenas para ajustes pontuais que não alteram hierarquia nem fluxo (ex.: rótulo, validação ou 1 campo simples em formulário existente), citando a tela/componente de referência.
> - **Tipo de mudança visual:** `Tela/modal novo` | `Evolução de tela existente` | `Ajuste pontual (dispensa mockup)`
> - **Referência existente no app (branch alvo):** `<tela/widget sendo evoluído ou tela-irmã do mesmo arquétipo em origin/feature/<slug> ou origin/main>`
> - **Delta visual *(obrigatório se evolução)*:**
>   - *Permanece igual:* `<blocos/seções que não devem ser redesenhados>`
>   - *O que muda / entra:* `<apenas o diff visual aprovado>`
> - **Componentes reais reutilizados:** `<WsPageHeader, WsCard, WsDialog, WsSearchBarWidget, ShimmerContainer, HoverableCard, widgets/service_order/*, widgets/form_fields/*>`
> - **Componentes novos do DS (se houver):** `<padrão visual que não existe hoje — indicar se vai para lib/widgets/design_system/ ou fica local; ou "nenhum">`
> - **Hierarquia e containers:** `<header, filtros, corpo, posição das ações primárias/secundárias; página nova vs dialog/drawer/bottom sheet>`
> - **Desktop vs Mobile:** `<o que colapsa, reorganiza ou vira menu/sheet; breakpoint WsScaffold = 800px>`
> - **Estados visuais:** `<empty state, loading (shimmer/spinner) e erro>`

## 4. Fora de Escopo
> O que explicitamente **não** será feito neste Module.

## 5. Critérios de Aceite Globais
- [ ] Critério verificável 1
- [ ] Critério verificável 2
- [ ] Novos flows E2E necessários: `<listar fluxos críticos novos ou "nenhum">`
- [ ] Smoke de deploy em QA e validação manual local aprovados (`human-gate`)
