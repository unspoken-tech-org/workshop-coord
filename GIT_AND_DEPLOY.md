# Política de Git, PRs e Deploys

Aplica-se aos quatro repositórios. §1–§4 valem para `workshop_rest_api` e `flutter-workshop-front`; §5 cobre as especificidades de `e2e-maestro` e `workshop-infra`. O workflow `plane-close-on-merge.yml` está presente nos quatro repos e só age em PRs para `feature/**`.

## 1. Branches e PRs

| Cenário | Branch | PR / Merge | Quem faz merge |
| :--- | :--- | :--- | :--- |
| **Module (padrão)** | `feature/<module-slug>` (a partir de `main`) | 1 PR final para `main` (`--merge`) após validação em QA | **Humano** |
| **Work Item de Module** | `<type>/WORKS-<id>-<slug>` (a partir de `feature/<module-slug>`) | Sub-PR para `feature/<module-slug>` (CI verde) | **Agente** |
| **Work Item avulso / Expand-Contract** | `<type>/WORKS-<id>-<slug>` (a partir de `main`) | PR direto para `main` (`--merge`) | **Humano** |
| **Hotfix com `main` suja** | `fix/WORKS-<id>-<slug>` (a partir de `release/X.Y`) | PR para `release/X.Y` → tag patch → PR de volta na `main` | **Humano** |

### Permissões e Convenções de PR
- **Título do PR:** usar `<type>(WORKS-<id>): <descrição curta>` (ex.: `feat(WORKS-12): adicionar filtro por status`) para vincular automaticamente GitHub ↔ Plane. Ao mergear um sub-PR em `feature/**`, o workflow `plane-close-on-merge.yml` move os `WORKS-<id>` do título/branch para `Done` e comenta o link do PR (secret `PLANE_API_KEY`).
- **E2E impactado (obrigatório em PRs de front/API):** seção no corpo do PR listando os flows do `e2e-maestro` afetados (identificadores `Semantics`, rotas, textos ou endpoints removidos/alterados, encontrados via `bash e2e-maestro/scripts/e2e-impactado.sh`), ou `nenhum`. Se a quebra for acidental (ex.: `Semantics(identifier:)` renomeado/removido sem decisão do PRD), restaurar no próprio PR; se faltar um `Semantics(identifier:)` no front, adicioná-lo no código em vez de usar coordenadas/labels no E2E. Não editar `e2e-maestro` no mesmo PR — no início da Task E2E do Module, `e2e-impactado.sh` é rodado uma vez sobre o diff acumulado (`origin/main..origin/feature/<module-slug>`) (ver [PLANE_WORKFLOW.md](./PLANE_WORKFLOW.md)).
- **Permitido ao agente:** abrir PRs, rodar CI e **mergear sub-PRs que não apontem para `main` nem `release/*`** (com CI verde), somente após o fechamento do Work Item no Plane estar registrado. Sub-PRs de itens `human-gate` são mergeados pelo usuário.
- **Proibido sem pedido explícito:** push direto em `main` ou `release/*`, squash/rebase em branch compartilhada, mergear PRs para `main` ou `release/*`, criar/mover/apagar tags `v*`, disparar deploy de **PRD** ou `terraform plan`/`apply`, ou relaxar políticas de GitHub Environments / ref guards.

## 2. Múltiplos Modules em Paralelo

- Cada Module vive em sua própria `feature/<module-slug>` cortada da `main`.
- Quando um Module entra na `main`, os demais `feature/*` ativos sincronizam com `git merge origin/main` (**nunca** `rebase` em branch compartilhada).
- **Flyway:** em caso de colisão de versão de migration (`V23`), o segundo Module a entrar na `main` renumera ao sincronizar. Dentro da **mesma onda** de um Module, serializar tasks com migration ou atribuir o número `V<nn>` exato em cada brief para evitar colisão entre sub-PRs paralelos.
- **QA único:** validar apenas um Module por vez em QA; avisar antes de sobrescrever QA em uso.
- **Dependência entre Modules:** registrar `Blocked by` no Plane e aguardar o primeiro entrar na `main`.

## 3. Fluxo de Deploy (QA e PRD)

1. **Sub-PRs (`feature/<module-slug>`):** apenas CI automatizado (`ci.yml`). Sem deploy de QA por sub-PR.
2. **Validação final (1 vez por Module):**
   - **Sincronização com `main`:** antes da Task E2E e do smoke em QA, sincronizar `feature/<module-slug>` com `origin/main` (`git merge origin/main`) nos repos do Module para resolver eventuais conflitos ou colisões de Flyway antes da validação final.
   - **Pré-requisito:** task E2E do Module concluída (matriz E2E completa verde contra `feature/<module-slug>`).
   - **Smoke de deploy em QA:** `workflow_dispatch` em `deploy-api-qa.yml` apontando para `feature/<module-slug>` (sem tag `-rc`). Conferir: run verde, Flyway validate OK, API healthy. QA usa dataset sintético (não restaura PRD), então serve só para validar o artefato (imagem, segredos, gateway, migrations), não o produto.
   - **Human Gate:** validação manual dos critérios de aceite do PRD no ambiente **local** (o mesmo, similar a PRD, usado no E2E), com o Front a partir de `feature/<module-slug>`.
   - **Migrations:** nunca editar uma migration já aplicada em QA; criar uma nova. Se acontecer, alinhar o banco de QA (schema + checksum no `flyway_schema_history`) antes do deploy.
3. **Merge na `main` (Humano):**
   - **API entra primeiro** (mantendo contrato aditivo compatível com o Front 1 versão atrás).
   - **Front entra depois.**
   - **`e2e-maestro` e `workshop-coord` entram por último** (logo após o Front, para os novos flows e docs/skills não ficarem à frente de um Front antigo na `main`).
4. **Produção (Humano):**
   - **API:** tag `vX.Y.Z` na `main` → `deploy-api-prod.yml` (exige: tag em `main`/`release/*`, `ci.yml` verde, aprovação no Environment `production`, e `allow_migrations=true` se houver Flyway).
   - **Front:** tag `vX.Y.Z` na `main` (com API já em PRD) → publica `/releases/latest`.
5. **Fechamento no Plane:** os Work Items do Module já fecham no merge dos sub-PRs; marcar o **Module** como `Done`, conferir itens `human-gate` pendentes e registrar a tag no comentário.

## 4. Regras de Segurança de Release

- **Migrations em Modules não publicados em PRD:** enquanto o Module ainda não foi para produção, ajustes de schema devem **alterar a migration já existente** do Module em vez de criar novas migrations incrementais.
- **Migrations em PRD são forward-only:** uma vez aplicada em produção, nunca alterar migration publicada; sempre avisar explicitamente no PR e no release quando houver migration Flyway.
- **Paridade QA ↔ PRD:** QA deve espelhar PRD (versões de software, limites de JVM/recursos, rede); diferenças devem ser mínimas e documentadas.
- **Expand/Contract:** quando um Module exigir deploy intermediário, o Work Item de *expand* sai como PR separado direto para `main`, sobe para PRD, e só depois o restante do Module entra.

## 5. Repositórios de apoio (`e2e-maestro` e `workshop-infra`)

### `e2e-maestro` (suíte E2E)

| Cenário | Branch | PR / Merge | Quem faz merge |
| :--- | :--- | :--- | :--- |
| **Work Item de Module** (inclui a task E2E do Module) | `<type>/WORKS-<id>-<slug>` (a partir de `feature/<module-slug>`) | Sub-PR para `feature/<module-slug>` (checks verdes) | **Agente** |
| **Flow quebrado bloqueando outro trabalho** (exceção de [PLANE_WORKFLOW.md](./PLANE_WORKFLOW.md) §3) | `<type>/WORKS-<id>-<slug>` | Sub-PR para `feature/<module-slug>` | **Agente** |
| Correção que precisa entrar na `main` sem Module | `fix/<slug>` a partir de `main` | PR para `main` | **Humano** |

- **Título:** `test(WORKS-<id>): <descrição>` (ou `fix`/`chore`).
- **Não crie tag:** o repo não publica artefato.
- **Impacto em flows/grupos:** `bash e2e-maestro/scripts/e2e-impactado.sh --range <base>..HEAD --api ../workshop_rest_api --groups` (ou `--groups-only` em sub-PRs); sem `grep` manual.
- Comandos de suíte e paralelismo: [e2e-maestro/AGENTS.md](../e2e-maestro/AGENTS.md) e `e2e-maestro/docs/quickstart.md`.

### `workshop-infra` (IaC / Tailscale)

| Cenário | Branch | PR / Merge | Quem faz merge |
| :--- | :--- | :--- | :--- |
| Mudança de política do tailnet | `infra/<slug>` a partir de `main` | 1 PR para `main` (fmt/validate no PR) | **Humano** |
| Aplicar a política (`operation=apply`) | — | — | **Humano** (dispatch com `plan_run_id` revisado) |

- **Permitido ao agente:** editar `tailscale/policy.hujson`, rodar `terraform fmt`/`validate`, abrir PR.
- **Proibido ao agente:** disparar `operation=plan`/`apply`, aprovar run, editar a política pelo painel da Tailscale.
- **Política do tailnet:** um caso em `tests` no `policy.hujson` para cada acesso liberado ou negado.
- Detalhes de fluxo, state no R2 e credenciais: [workshop-infra/AGENTS.md](../workshop-infra/AGENTS.md) e `workshop-infra/README.md`.

## 6. Higiene de Checkouts Principais e Worktrees

- **Diretórios principais sempre em `main` limpo:** os 5 repositórios sob `/home/ornelas/Documentos/repositorios/workshop-fe-be/` devem permanecer em `main` sincronizado com `origin/main`, sem edições em andamento. Todo trabalho em branch (`feature/*`, `feat/*`, `fix/*`, `docs/*`, `chore/*`) deve ocorrer em worktree isolado (`isolation: "worktree"` no T3 Code ou `git worktree add`).
- **Auditoria sem checkout:** ao inspecionar uma branch de feature a partir da raiz multi-repo, ler sempre `origin/<branch>` (nunca assumir que o diretório principal está naquela branch).
- **Diagnóstico e limpeza segura:** rodar `bash workshop-coord/scripts/check-workspace.sh` para verificar o estado dos 5 checkouts principais e symlinks de skills, ou `bash workshop-coord/scripts/check-workspace.sh --clean` para remover worktrees limpos/pushados, podar branches locais obsoletas e atualizar `main`.
