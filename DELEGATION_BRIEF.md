# Brief de Delegação

Para o **coordenador**. O subagente nunca lê este arquivo: recebe só o brief concreto que o coordenador monta a partir dele.

Camadas: **axiomas** (aqui) → **template por tipo** ([briefs/](./briefs/)) → **brief concreto** (perguntas e cenários de teste da tarefa). Fatos de código ficam no `AGENTS.md` de cada repo; procedimento (branches, estados, PR) em [GIT_AND_DEPLOY.md](./GIT_AND_DEPLOY.md) e [PLANE_WORKFLOW.md](./PLANE_WORKFLOW.md). O que um script verifica sai daqui.

## 1. Axiomas de julgamento (máx. 8)

Cada axioma traz o caso real que o originou. Caso novo: vira exemplo de um axioma existente; só vira axioma se nenhum cobrir. Lista cheia → fundir ou cortar.

1. **Todo estado assíncrono assenta.** Disparo duplo, tela fechada no meio, resposta antiga chegando depois — o carregamento termina e o resultado é o da última intenção. *Ex.: PR front#93, `refresh()` durante `reload()` deixava o loader eterno.*
2. **Dado do usuário não é descartado por efeito colateral.** Recarga, navegação ou erro não apagam formulário, rascunho ou seleção. *Ex.: PR front#93, refresh ao voltar sobrescrevia a edição do aparelho e os telefones secundários.*
3. **Falha preserva o último estado válido.** Erro transitório não zera o que já estava carregado. *Ex.: PR front#93, falha na releitura escondia o template do modal PRONTO.*
4. **Identidade é por conteúdo.** Chaves, comparações e caches não dependem de identidade de objeto. *Ex.: PR front#93, `ValueKey(phones.hashCode)`.*
5. **Contrato externo é invariante salvo decisão explícita.** Formato salvo na API, rotas e identificadores usados por E2E não mudam sem estar no brief; mudança declarada vira "E2E impactado". *Ex.: PR front#94 removeu `body.badge.*` usados pelo flow f26.*
6. **Comportamento só existe se um teste o prova.** Toda correção vem com um teste que falha sem ela. Antes de apagar um teste, aponte por nome o teste que continua provando cada comportamento ainda vivo; um caso por linha, nunca agregado.
7. **Decisão de arquitetura e layout/UX é do coordenador (aprovada pelo usuário).** O brief entrega a decisão tomada; o subagente executa — se encontrar lacuna visual relevante não coberta por `CONVENTIONS.md` ou pela referência do brief, para e sinaliza `human-gate` em vez de inventar.
8. **Remoção e mudança de contrato não deixam referência defasada.** Ao remover um símbolo ou alterar flags/CLIs operacionais da stack, atualize no mesmo PR/Module toda doc de entrada que os cita (`CONVENTIONS.md`, `AGENTS.md`, `SKILL.md`, `docs/quickstart.md`).

## 2. Montagem do brief

1. Escolher o template do tipo em [briefs/](./briefs/) (`front-tela-estado.md`, `back-endpoint-migration.md`, `e2e-flows.md`; sem template → partir dos axiomas).
2. Para cada axioma aplicável, escrever **perguntas concretas** sobre os arquivos da tarefa.
3. Escrever os **cenários de teste de aceite** (nome + comportamento esperado). Obrigatório: o subagente implementa até eles passarem e pode acrescentar outros.
4. Preencher escopo (arquivos permitidos/proibidos — evitando sobreposição em arquivos compartilhados na mesma onda; quando houver migration Flyway em paralelo, fixar o número exato `V<nn>` no brief; quando API e Front rodarem em paralelo, fixar JSON de request/response e códigos de erro), branch base/destino, comandos de validação e formato de relatório do template.
5. **Primeiro passo do brief:** `git fetch && git merge origin/<base>`; resolver conflito antes de editar código.
6. **Fechar o brief com as duas linhas verificáveis:** `bash e2e-maestro/scripts/e2e-impactado.sh --range <base>..HEAD --api ../workshop_rest_api --groups` (ou `--groups-only` para rodar só os grupos afetados; sem `grep` manual em `flows/`) e `PR <URL>, head <SHA>, checks and reviews <estado>, model <harness:modelo> effort <n>`.

## 3. Revisão por onda

Todos os sub-PRs concluídos de uma onda (`Easy`, `Medium` e `Hard`, com CI verde) são revisados **em lote por um modelo `Hard`** antes do merge em `feature/<module-slug>` (e antes do `Human Gate / Review`). Se a onda ultrapassar 3–4 PRs ou ~1.000 linhas de diff, dividir em 2 lotes (ex.: por repositório).

- **Ambiente integrado local:** para cada repo com sub-PRs na onda, o revisor cria uma worktree temporária em detached HEAD (`git worktree add --detach <path> origin/feature/<module-slug>`), faz `git merge --no-ff` das sub-branches da onda e **remove a worktree** ao terminar. Se houver **2+ sub-PRs no mesmo repo**, roda build/testes uma única vez na worktree integrada (com 1 sub-PR, o CI do próprio PR já basta). Conflito de merge na montagem não é resolvido pelo revisor — vira achado da onda. O revisor **nunca** edita código para correção, não faz `push` e não mergeia no GitHub.
- **Entrada do revisor:** lista de `(WORKS-<id>, PR URL, brief original, saída de e2e-impactado.sh)` de cada sub-PR da onda (confere aderência aos axiomas, à especificação/referência visual do brief e se houve quebra acidental de contrato/`Semantics` que deva ser restaurada no próprio PR).
- **Check visual da onda (Front):** quando a onda incluir mudanças visuais em `flutter-workshop-front`, o **Orquestrador** (ou um teste temporário não commitado na worktree integrada descartável, respeitando a regra de o revisor nunca commitar/dar push) captura **prints reais das telas alteradas** (Desktop e Mobile, quando aplicável) — preferencialmente via `flutter test` usando `test/support/baseline_capture.dart` (ver [MOCKUP_GUIDE.md](./MOCKUP_GUIDE.md) §1) ou via Flutter Web/preview — e apresenta ao usuário para validação visual antes do merge em `feature/<module-slug>`.
- **Saída do revisor:** achados agrupados **por `WORKS-<id>` / PR** + seção **Cross-PR / Integração da onda** (incoerências entre PRs do lote, conferindo explicitamente DTO/erros da API ↔ model/parser do Flutter quando ambos estiverem na onda) + as duas seções abaixo:

**Falhas de julgamento** — só com evidência (achado concreto → decisão do modelo que levou a ele), classificadas por causa:

| Causa | Onde corrigir |
| :--- | :--- |
| Brief incompleto (coordenador não decompôs o axioma) | template do tipo ou este arquivo |
| Convenção não documentada | `AGENTS.md` do repo |
| Limite do modelo (estava no brief e errou) | [MODEL_ROUTING.md](./MODEL_ROUTING.md) |
| Verificável por máquina | script em `scripts/` |
| Pontual | nada |

**Sugestões de melhoria** — arquivo + texto proposto, ou `nenhuma`. O revisor não edita o `workshop-coord`: o coordenador registra no comentário de revisão de cada Work Item e propõe a mudança ao usuário quando a causa se repete ou é grave. PRs aprovados da onda já fecham no Plane e são mergeados em `feature/<module-slug>`; apenas os PRs com achados voltam ao agente com o mesmo brief + achados (**máx. 2 rodadas** em `Easy`/`Medium` — se persistir, escalar o item para `Hard`, ou `human-gate` se houver ambiguidade de requisito). A re-checagem pelo revisor `Hard` roda em sessão nova e valida **apenas os PRs corrigidos**, sem refazer o review da onda inteira.
