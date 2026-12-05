# Template — Front: tela / estado

Copiar, preencher os `<...>` e apagar o que não se aplica.

**Objetivo:** <uma frase> — `WORKS-<id>`
**Repo:** `flutter-workshop-front` · base `<feature/...>` · PR para `<feature/...>` (nunca `main`, não mergear)
**Ler antes:** `AGENTS.md` do repo
**Escopo:** pode alterar `<arquivos>`; não alterar `<arquivos>`
**Antes de começar:** `git fetch && git merge origin/<base>`; resolver conflito antes de editar.
**Decisões já tomadas:** <arquitetura/abordagem>
**Layout & Referência visual:** <hierarquia/containers aprovados; tela/widget real ou tela-irmã do mesmo arquétipo na `main`; componentes de `lib/widgets/design_system/` a reutilizar (`WsPageHeader`, `WsCard`, `WsDialog`, etc.) respeitando `lib/core/design/ws_theme.dart`; Desktop vs Mobile; estados vazio/loading/erro — ou "sem mudança visual". Não inventar novos padrões visuais fora do brief; lacuna visual relevante → parar e sinalizar `human-gate`>

**Perguntas a responder no relatório:**
- Se `<operação>` for disparada de novo durante a anterior, o loader termina? Qual resultado vence?
- Com `<tela>` em modo edição/formulário preenchido, o que `<recarga/navegação>` faz com os dados?
- Se `<chamada>` falhar, o que continua na tela?
- Alguma `Key`/comparação depende de identidade de objeto?
- Quais identificadores `Semantics`, rotas ou textos mudaram? Rode `bash e2e-maestro/scripts/e2e-impactado.sh <base>..HEAD ../flutter-workshop-front` (ou `nenhum`); `grep` em `flows/` só para rotas, textos e endpoints.
- Alguma decisão de layout/UX não estava no brief? Se sim, sinalizou como `human-gate` em vez de inventar?

**Cenários de teste de aceite:**
- <nome>: <ação> → <resultado esperado>
- <corrida>: <ação durante carregamento> → loader assenta
- <preservação>: <edição + recarga> → dados mantidos
- <erro>: <falha na chamada> → estado anterior mantido

**Validação:** `flutter pub get && dart format lib test && flutter analyze && flutter test`

**Relatório (pt-BR):** mudanças; arquivos; respostas às perguntas; testes (quais falham sem a correção); E2E impactado; saída dos comandos; última linha `PR <URL>, head <SHA>, checks and reviews <estado>, model <harness:modelo> effort <n>`.
