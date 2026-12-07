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
- **Flows impactados:** rodar `bash e2e-maestro/scripts/e2e-impactado.sh --range origin/main..origin/feature/<module-slug> --api ../workshop_rest_api --groups` e checar rotas/textos/endpoints alterados no PRD.
- **Regras de escrita:** consultar identificadores existentes via `bash e2e-maestro/scripts/semantics-index.sh --filter <re>` antes de escrever flows; usar sempre `Semantics(identifier:)` (`id:`), nunca `point:`; registrar todo flow novo em um grupo de `scripts/run-suite.sh` (`check-e2e.sh` bloqueia flows órfãos e seletores `id:` ausentes no Flutter); respeitar execução sequencial por stack com chave padrão (`run-matrix.sh --jobs 4` ou `run-suite.sh --jobs N` ou `scripts/keygen.sh`); restaurar `proxy-mode.sh pass` se alterar o proxy; em falhas, triar via `triage.sh` → `trace.sh` → `api-log.sh` (sem ler logs brutos).

## Grupos E2E por impacto (sub-PRs)

`bash e2e-maestro/scripts/e2e-impactado.sh --groups-only` traduz o diff (front, API e o próprio `e2e-maestro`) nos grupos do `run-suite.sh` — sem grep manual e sem lista fixa neste brief:

```bash
# Sub-PR: roda só o que o diff impacta (1–2 min no caminho comum)
bash e2e-maestro/scripts/run-suite.sh \
  $(bash e2e-maestro/scripts/e2e-impactado.sh --range origin/main..HEAD \
      --api ../workshop_rest_api --groups-only)

# Mesma lista sem git diff (CI):
git diff --name-only origin/main...HEAD \
  | bash e2e-maestro/scripts/e2e-impactado.sh --files - --groups-only

# Relatório para a seção "E2E impactado" do PR:
bash e2e-maestro/scripts/e2e-impactado.sh --range origin/main..HEAD \
  --api ../workshop_rest_api --groups
```

- **Sub-PR:** registre a lista de grupos devolvida no relatório. `--groups-only` nunca vem vazio: sem alteração de código do app (só docs/README/teste unitário) ele cai em `smoke` (sanidade barata, fora da matriz default).
- **Matriz completa é obrigatória** no fechamento do Module na `main` e sempre que o diff tocar arquivo transversal (`lib/core/`, `lib/main.dart`, `lib/app_route.dart`, `pubspec.*`, migrations da API, `scripts/`, seeds/cenários, boot do app). O script já devolve a matriz completa nesses casos (e em qualquer caminho de código fora do mapa): não contorne a seleção para "economizar" tempo.
- O mapa caminho -> grupos e o racional de cada fallback estão em `e2e-maestro/docs/suite-paralela.md`; `bash e2e-maestro/scripts/test-e2e-impactado.sh` valida o mapa e roda no `check-e2e.sh`.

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

**Validação:** `FRONT_DIR=<caminho-do-front> bash e2e-maestro/scripts/check-e2e.sh` (passar `FRONT_DIR` quando em worktree para o check `4m` de `Semantics` não cair em `SKIP`), `bash e2e-maestro/scripts/doctor.sh` (antes de dirigir a stack), `bash e2e-maestro/scripts/run-flow.sh <flow>` para cada flow novo/alterado e matriz E2E completa (`bash e2e-maestro/scripts/run-matrix.sh --jobs 4 [--api-dir ... --front-dir ... --session ...]`, ou `run-suite.sh --jobs 4` se o `w1` já estiver de pé).

**Relatório (pt-BR):** flows criados/alterados; arquivos; respostas às perguntas; resultado de `check-e2e.sh` e da matriz E2E; última linha `PR <URL>, head <SHA>, checks and reviews <estado>, model <harness:modelo> effort <n>`.

## Grupo ocom (WAHA) em worker efêmero

O grupo `ocom` (operação comercial da OS) é o único que roda com o WhatsApp automático
ligado: `scripts/waha-group.sh up` sobe o Fake WAHA e religa a API do ambiente com
`WHATSAPP_PROVIDER=waha`; o `down` depois religa a API em `noop`. São **dois boots da API**
por execução do grupo. No worker que a suíte destrói em seguida o segundo boot é
desperdício — desde WORKS-69 o `run-suite.sh` pode pulá-lo.

**O que o `run-suite.sh --jobs N` já garante sozinho** (não precisa fazer nada):

- `ocom` é sempre o **último** grupo da fila do worker que o recebe (`G` fica logo antes);
- com 2+ workers ativos o `ocom` **não cai no `w1`** (o único worker que a suíte não
  derruba) — ele vai para um worker efêmero `k >= 2`;
- sendo o último grupo de um worker efêmero (API subida por esta execução, sem
  `--keep-workers`), o teardown roda com `E2E_WAHA_SKIP_TEARDOWN_REBOOT=1`: derruba o Fake
  WAHA e limpa `waha-group.state`, mas não religa a API — ela cai no `workers-down.sh`
  (1 boot economizado; o log do worker registra a decisão).

**Regras para agentes e desenvolvedores:**

- **Nunca** exporte `E2E_WAHA_SKIP_TEARDOWN_REBOOT=1` à mão em worker reutilizado, no
  `w1`, com `E2E_KEEP_WORKERS=1`/`--keep-workers` ou em uso manual
  (`waha-group.sh up … down`): sem o reboot de restauração a API fica com
  `WHATSAPP_PROVIDER=waha` apontando para um Fake WAHA que já morreu, e todo flow que
  espera `noop`/`DISABLED` falha por motivo falso. Com a variável ausente (ou `=0`) o
  `down` faz o teardown completo, que é o padrão correto fora do worker efêmero.
- Só use a variável quando a API for mesmo derrubada na sequência (ex.: um
  `workers-down.sh --only <k>` logo depois). É uma otimização de tempo, não um estado
  normal.
- **Nunca rode nada depois do `ocom` com o reboot pulado** — em especial o `ocomoff`
  (bloqueios com WhatsApp desconectado): ele exige a API em `noop` e precisa rodar
  **antes** do `ocom`. Se precisar rodar os dois num worker só, passe-os na ordem
  `ocomoff ocom` (o escalonador paralelo já faz isso) e deixe o reboot completo ligado,
  ou rode o `ocomoff` antes em outra execução.
- Fluxo avulso que precisa do WAHA continua sendo `waha-group.sh up`, `run-flow.sh …`,
  `waha-group.sh down` (sem a variável).
- **Validação** (não toca na stack): `bash e2e-maestro/scripts/test-lpt.sh` (ordem/alocação
  do `ocom`), `bash e2e-maestro/scripts/tests/test-waha-teardown.sh` (ramos do teardown) e
  `bash e2e-maestro/scripts/check-e2e.sh`, que roda os dois.
