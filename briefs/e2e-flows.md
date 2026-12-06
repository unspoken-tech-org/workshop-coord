# Template — E2E: flows Maestro

Copiar, preencher os `<...>` e apagar o que não se aplica.

**Objetivo:** <uma frase> — `WORKS-<id>`
**Repo:** `e2e-maestro` · base `<feature/...>` · PR para `<feature/...>` (nunca `main`, não mergear)
**Ler antes:** `AGENTS.md` do repo
**Escopo:** pode alterar `<flows/scripts em e2e-maestro>`; **não alterar** `workshop_rest_api` nem `flutter-workshop-front` (se faltar `Semantics(identifier:)` no Front, parar e reportar ao coordenador em vez de usar coordenadas ou texto frágil).
**Antes de começar:** `git fetch && git merge origin/<base>`; resolver conflito antes de editar.
**Alvo da suíte:** stack rodando contra `origin/feature/<module-slug>` (já sincronizada com `origin/main` na API e no Front).
**Decisões já tomadas:**
- **Flows novos (PRD):** `<listar fluxos críticos previstos nos critérios de aceite>`
- **Flows impactados:** rodar `bash e2e-maestro/scripts/e2e-impactado.sh origin/main..origin/feature/<module-slug> flutter-workshop-front` e checar rotas/textos/endpoints alterados no PRD.
- **Regras de escrita:** usar sempre `Semantics(identifier:)` (`id:`), nunca `point:`; respeitar execução sequencial por stack com chave padrão (`run-suite.sh --jobs N` ou `scripts/keygen.sh`); restaurar `proxy-mode.sh pass` se alterar o proxy; em falhas, triar via `triage.sh` → `trace.sh` → `api-log.sh` (sem ler logs brutos).

**Perguntas a responder no relatório:**
- Todos os flows apontados por `e2e-impactado.sh` e pelas mudanças de contrato do PRD foram atualizados?
- Algum flow precisou de `point:` ou texto frágil por falta de `Semantics(identifier:)` no Front? *(Se sim, parar e informar qual identificador falta.)*
- A matriz E2E completa passou contra `feature/<module-slug>`?

**Flows / cenários de aceite:**
- <flow-novo-ou-alterado.yaml>: <passo principal> → <asserção final esperada>

**Validação:** `bash e2e-maestro/scripts/check-e2e.sh`, `bash e2e-maestro/scripts/doctor.sh` (antes de dirigir a stack), `bash e2e-maestro/scripts/run-flow.sh <flow>` para cada flow novo/alterado e matriz E2E completa (`bash e2e-maestro/scripts/run-suite.sh ...`).

**Relatório (pt-BR):** flows criados/alterados; arquivos; respostas às perguntas; resultado de `check-e2e.sh` e da matriz E2E; última linha `PR <URL>, head <SHA>, checks and reviews <estado>, model <harness:modelo> effort <n>`.
