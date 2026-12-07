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

## Diretrizes de otimização (não automatizáveis)

O `bash e2e-maestro/scripts/check-e2e.sh` barra o que é determinístico (teto de 50 comandos por flow, `extendedWaitUntil` até 15000 ms, `waitForAnimationToEnd`, `retry:`, `tapOn` sem `id:`, `scroll`/`swipe` cego). Estas decisões continuam com quem escreve o flow:

- **Setup pelo caminho mais curto:** monte a massa via API/cenário (`db/scenarios/*.sh` + `scripts/api.sh`, ou SQL em `db/sql/scenarios/`) e use a UI só para o que é objeto do teste. Cadastrar pela interface dentro de um flow que testa outra coisa dobra o tempo sem cobrir nada de novo.
- **1 flow = 1 jornada:** um objetivo por flow; cenários independentes viram flows separados (o `run-suite.sh` os distribui em lotes/workers) em vez de uma sequência longa com estado herdado, que também esconde a causa da falha.
- **Reaproveite o grupo `base`** quando o cenário é `seed = none`: flow sem massa específica entra em `BASE_FLOWS` (roda sobre o reset base) em vez de abrir grupo novo — cada grupo extra custa mais um seed e reduz o paralelismo.
- **Recarga do app é hipótese, não etapa:** se o flow precisa relançar o app, ele está provando persistência — registre `# PERSISTENCE_RELOAD: <motivo>` na linha anterior do `launchApp`/`runFlow`; a partir da 2ª recarga sem justificativa o `check-e2e.sh` falha. Para navegar no meio do flow use `subflows/nav_*.yaml` (não relançam o app).
- **Asserção negativa é regra de negócio:** mais de 2 `assertNotVisible` no mesmo flow pede `# BUSINESS_RULE: <motivo>`; prefira `extendedWaitUntil` na condição real da UI a espera fixa, e `scrollUntilVisible` a `scroll`/`swipe` cego.
- **Alvo de tempo:** cada flow abaixo de ~30 s (WARN do `run-suite.sh`) e sem novo débito na allowlist legada `scripts/lint-allowlist.tsv`; se estourar, otimize a navegação intra-flow antes de aumentar timeout.

**Perguntas a responder no relatório:**
- Todos os flows apontados por `e2e-impactado.sh` e pelas mudanças de contrato do PRD foram atualizados?
- Algum flow precisou de `point:` ou texto frágil por falta de `Semantics(identifier:)` no Front? *(Se sim, parar e informar qual identificador falta.)*
- A matriz E2E completa passou contra `feature/<module-slug>`?

**Flows / cenários de aceite:**
- <flow-novo-ou-alterado.yaml>: <passo principal> → <asserção final esperada>

**Validação:** `bash e2e-maestro/scripts/check-e2e.sh`, `bash e2e-maestro/scripts/doctor.sh` (antes de dirigir a stack), `bash e2e-maestro/scripts/run-flow.sh <flow>` para cada flow novo/alterado e matriz E2E completa (`bash e2e-maestro/scripts/run-suite.sh ...`).

**Relatório (pt-BR):** flows criados/alterados; arquivos; respostas às perguntas; resultado de `check-e2e.sh` e da matriz E2E; última linha `PR <URL>, head <SHA>, checks and reviews <estado>, model <harness:modelo> effort <n>`.
