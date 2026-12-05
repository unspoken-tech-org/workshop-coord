# PRD — <Título da Feature / Iniciativa>

- **Module no Plane:** `<nome-do-module>`
- **Repositórios afetados:** `workshop_rest_api`, `flutter-workshop-front` *(ajustar conforme necessário)*
- **Status:** Rascunho | Em revisão | Aprovado

---

## 1. Objetivo e Contexto
> Qual problema estamos resolvendo e por que agora? (2–5 linhas)

## 2. Regras de Negócio e Contratos
> Endpoints, payloads, estados, validações, regras de permissão, impactos em banco/Flyway.
> - **Compatibilidade API → Front:** a API sempre sobe primeiro; manter contrato **aditivo** compatível com o Front 1 versão atrás. Se houver mudança incompatível, explicitar o plano de *expand/contract* (com Work Item de *expand* separado).

## 3. UI / Layout e Fluxo Visual *(obrigatória se houver mudança visual em `flutter-workshop-front`)*
> Para tela nova, reestruturação de layout ou fluxo visual relevante, o Orquestrador segue [MOCKUP_GUIDE.md](./MOCKUP_GUIDE.md) e [templates/ws-mockup-kit.html](./templates/ws-mockup-kit.html) (lendo `ws_theme.dart`, `lib/widgets/design_system/` e a tela real ou 1 tela-irmã do mesmo arquétipo na `main`) para gerar e apresentar um **mockup HTML (Desktop + Mobile)** via `html_render` fiel ao app real para aprovação antes de publicar o PRD. Para ajustes pontuais (ex.: campo em formulário existente), basta citar a tela/componente de referência.
> - **Referência existente no app:** `<tela/widget sendo evoluído ou tela-irmã do mesmo arquétipo na main>`
> - **Componentes `Ws*` reutilizados:** `<WsPageHeader, WsCard, WsDialog, WsTimeline, badges/visuals existentes>`
> - **Componentes novos do DS (se houver):** `<padrão visual que não existe hoje — indicar se vai para lib/widgets/design_system/ ou fica local; ou "nenhum">`
> - **Hierarquia e containers:** `<header, filtros, corpo (lista/tabela/cards), posição das ações primárias/secundárias; página nova vs dialog/drawer/bottom sheet>`
> - **Desktop vs Mobile:** `<o que colapsa, reorganiza ou vira menu/sheet>`
> - **Estados visuais:** `<empty state, loading (skeleton/spinner) e erro>`

## 4. Fora de Escopo
> O que explicitamente **não** será feito neste Module.

## 5. Critérios de Aceite Globais
- [ ] Critério verificável 1
- [ ] Critério verificável 2
- [ ] Novos flows E2E necessários: `<listar fluxos críticos novos ou "nenhum">`
- [ ] Validação manual em QA aprovada (`human-gate`)
