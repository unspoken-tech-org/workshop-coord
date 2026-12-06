# Template — E2E: flows Maestro

Copiar, preencher os `<...>` e apagar o que não se aplica.

**Objetivo:** <uma frase> — `WORKS-<id>`
**Repo:** `e2e-maestro` · base `<feature/...>` · PR para `<feature/...>` (nunca `main`, não mergear). Abrir o PR com `gh pr create` **de dentro do repo filho** (`cd e2e-maestro`), nunca da raiz do workspace.
**Ler antes:** `AGENTS.md` do repo
**Escopo:** pode alterar `<flows/scripts em e2e-maestro>`; **não alterar** `workshop_rest_api` nem `flutter-workshop-front` (se faltar `Semantics(identifier:)` no Front, parar e reportar ao coordenador em vez de usar coordenadas ou texto frágil).
**Antes de começar:** `git fetch && git merge origin/<base>`; resolver conflito antes de editar.
**Alvo da suíte (stack na ref da feature, API e Front):**
- Matriz: `bash e2e-maestro/scripts/run-suite.sh --jobs 2 --ref origin/feature/<slug> --front-ref origin/feature/<slug>` (sobe os w2..N nas refs, recusa stack em outra ref e aborta se o Flyway divergir do w1).
- w1 avulso: `api-start.sh --ref origin/feature/<slug>` e `web-start.sh --ref origin/feature/<slug>` (o `FRONT_DIR` padrão costuma estar na `main`).
- `doctor.sh` só **depois** da stack de pé (antes disso só reporta FAIL); ele imprime o SHA de API e Front em uso.
**Decisões já tomadas:**
- **Flows novos (PRD):** `<listar fluxos críticos previstos nos critérios de aceite>`
- **Flows impactados:** o intervalo é **do Front**, com o checkout do Front: `bash e2e-maestro/scripts/e2e-impactado.sh origin/main..origin/feature/<slug> <checkout do flutter-workshop-front>` (nunca um intervalo do `e2e-maestro`). Checar também rotas/textos/endpoints do PRD.
- **Seeds/cenários:** revisar comentários de `db/sql` e `db/scenarios` que citam nomes antigos (tabelas, endpoints, telas renomeados).
- **Falhas conhecidas:** só entram em `flows/known-failures.tsv` (`flow motivo WORKS-id expira`) com motivo e prazo; saem como `KNOWN` e não contam no exit. Quarentena com o menor escopo: se só parte do flow depende do bloqueio, separe a parte independente num flow sem quarentena. O `WORKS-id` é a WI que vai corrigir o flow e segue aberta após o merge (nunca a WI do próprio PR). Falha `NOVA` = trabalho deste PR.
- **Em falha:** rodar de novo **só os grupos vermelhos** com o comando que o resumo imprime (`run-suite.sh ... --rerun-failed <suite-result-*.tsv>`), nunca a matriz inteira.
- **Regras de escrita:** usar sempre `Semantics(identifier:)` (`id:`), nunca `point:`; respeitar execução sequencial por stack com chave padrão (`run-suite.sh --jobs N` ou `scripts/keygen.sh`); restaurar `proxy-mode.sh pass` se alterar o proxy; em falhas, triar via `triage.sh` → `trace.sh` → `api-log.sh` (sem ler logs brutos).
- **Pronto para sub-PR que mexe só em seed/schema do e2e:** `db-seed.sh --reset` sem erro → `run-suite.sh smoke` → só os grupos afetados. Mapa (o `e2e-impactado.sh` não lê diff de `db/`): `db/sql/0*.sql` afeta todos os grupos; `db/scenarios/<x>.sh` afeta só o grupo dele (`onda2_lote_a..f.sh` → `A..F`, `w2f2_cnpj.sh` → `cnpj`, `works17_operacao_comercial.sh` → `ocom`; `onda2_lote_a.sh` e `onda2_lote_e.sh` também alimentam `G`). A matriz completa é obrigatória só no fechamento da `feature/*`, antes dos PRs para a `main`.

**Perguntas a responder no relatório:**
- Todos os flows apontados por `e2e-impactado.sh` e pelas mudanças de contrato do PRD foram atualizados?
- Algum flow precisou de `point:` ou texto frágil por falta de `Semantics(identifier:)` no Front? *(Se sim, parar e informar qual identificador falta.)*
- A matriz E2E passou contra `feature/<slug>` (API e Front na ref) com 0 `NOVA`? Quais `KNOWN` restaram?

**Flows / cenários de aceite:**
- <flow-novo-ou-alterado.yaml>: <passo principal> → <asserção final esperada>

**Validação:** `bash e2e-maestro/scripts/check-e2e.sh`, `bash e2e-maestro/scripts/run-flow.sh <flow>` para cada flow novo/alterado, `doctor.sh` com a stack de pé e a matriz (ou, em sub-PR de seed/schema, o critério acima).

**Relatório (pt-BR):** flows criados/alterados; arquivos; respostas às perguntas; resultado de `check-e2e.sh` e da matriz E2E (resumo com `NOVA`/`KNOWN`); última linha `PR <URL>, head <SHA>, checks and reviews <estado>, model <harness:modelo> effort <n>`.
