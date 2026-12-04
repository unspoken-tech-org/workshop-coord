# Template — Front: tela / estado

Copiar, preencher os `<...>` e apagar o que não se aplica.

**Objetivo:** <uma frase> — `WORKS-<id>`
**Repo:** `flutter-workshop-front` · base `<feature/...>` · PR para `<feature/...>` (nunca `main`, não mergear)
**Ler antes:** `AGENTS.md` do repo
**Escopo:** pode alterar `<arquivos>`; não alterar `<arquivos>`
**Decisões já tomadas:** <arquitetura/abordagem>

**Perguntas a responder no relatório:**
- Se `<operação>` for disparada de novo durante a anterior, o loader termina? Qual resultado vence?
- Com `<tela>` em modo edição/formulário preenchido, o que `<recarga/navegação>` faz com os dados?
- Se `<chamada>` falhar, o que continua na tela?
- Alguma `Key`/comparação depende de identidade de objeto?
- Quais identificadores `Semantics`, rotas ou textos mudaram? Saída de `grep -rn` em `e2e-maestro/flows` (ou `nenhum`).

**Cenários de teste de aceite:**
- <nome>: <ação> → <resultado esperado>
- <corrida>: <ação durante carregamento> → loader assenta
- <preservação>: <edição + recarga> → dados mantidos
- <erro>: <falha na chamada> → estado anterior mantido

**Validação:** `flutter pub get && dart format lib test && flutter analyze && flutter test`

**Relatório (pt-BR):** mudanças; arquivos; respostas às perguntas; testes (quais falham sem a correção); E2E impactado; saída dos comandos; última linha `PR <URL>, head <SHA>, checks and reviews <estado>`.
