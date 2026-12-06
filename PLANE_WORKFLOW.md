# Fluxo Operacional no Plane (`WORKS`)

Projeto Plane: **`WorkshopEletroluk` (`WORKS`)**.

## 1. Onde mora cada informação

| Camada | Onde mora |
| :--- | :--- |
| **Documentação viva / PRD** | Plane → **Pages** |
| **Agrupamento de entrega** | Plane → **Modules** |
| **Tarefas executáveis** | Plane → **Work Items** |
| **Dependências / Paralelismo** | Plane → **Relations** (`Blocked by` / `Blocking`) |
| **Ideias futuras** | Plane → **Intake** |
| **Investigações / Spikes** | Plane → **Work Item** com label `spike` |
| **Regras de código** | Git (`<repo>/AGENTS.md`, `CONVENTIONS.md`, ADRs) |

## 2. Estados, Labels e Dificuldade

- **States:** `Backlog` → `Todo` → `In Progress` → `Human Gate / Review` → `Done` (ou `Cancelled`).
- **Labels:**
  - Repositório: `backend`, `frontend`, `e2e`, `infra`
  - Controle: `human-gate`, `spike`
  - Agente (`<harness>:<modelo>`): `pi:deepseek-v4.1`, `claude-code:opus-5.5`, `antigravity:gemini-4-neon` (indica o agente principal que executou o Work Item)
- **Estimate (Categorias de dificuldade):** `Easy`, `Medium`, `Hard` — o mapeamento de provider/modelo por dificuldade vive em [MODEL_ROUTING.md](./MODEL_ROUTING.md).

## 3. Ciclo de 4 Fases

> **Quando usar Module vs Work Item avulso:** usar **Work Item avulso** (PR direto para `main`, sem PRD/Module, mantendo revisão `Hard` antes do `Human Gate`) para 1–2 itens isolados no mesmo repositório; usar **Module** (`feature/<module-slug>`) quando houver 3+ itens, múltiplas ondas ou coordenação entre repositórios.

1. **PRD na Page (`human-gate`):** redigir o rascunho do PRD seguindo [PRD_TEMPLATE.md](./PRD_TEMPLATE.md) e apresentá-lo ao usuário para revisão; **nunca publicar a Page nem criar o Module no Plane antes da aprovação explícita do usuário**. Quando houver tela/modal novo ou evolução de UI relevante em `flutter-workshop-front` (ver critério em `PRD_TEMPLATE.md` §3), seguir [MOCKUP_GUIDE.md](./MOCKUP_GUIDE.md) e [templates/ws-mockup-kit.html](./templates/ws-mockup-kit.html) sobre a **branch base atual** (`origin/feature/<module-slug>` se existir, senão `origin/main`) — capturando antes o *baseline* PNG real via `flutter test` (`test/support/baseline_capture.dart`) quando aplicável — para apresentar um **mockup interativo (`html_render`, Desktop + Mobile, com `Atual ↔ Proposto` para evoluções)** validado via `html_preview` e sinalizando qualquer componente novo do DS antes de quebrar em Work Items. Somente após aprovado, criar a Page e o Module correspondente no Plane.
2. **Quebra em Work Items:** revalidar o PRD contra a `main`, criar Work Items com label de repo, Estimate, *Pronto quando* verificável e relações `Blocked by`.
   - **Task E2E do Module:** criar junto um Work Item `Atualizar flows E2E — <module>` (label `e2e`), já trazendo os **novos flows E2E** previstos nos critérios de aceite do PRD. É executado ao final do Module, após sincronizar `feature/<module-slug>` com `origin/main` (`git merge origin/main`): roda `e2e-impactado.sh` uma vez sobre o diff acumulado (`origin/main..origin/feature/<module-slug>`) para capturar flows existentes afetados por mudanças intencionais de contrato, implementa/ajusta os flows e fecha com a matriz E2E completa passando contra `feature/<module-slug>`. **Bloqueia o PR do Module para `main`.**
   - **Exceção:** se a quebra afetar um flow usado para validar outro trabalho em andamento, corrigir imediatamente em PR próprio no `e2e-maestro`.
3. **Orquestração:**
   - **Abertura do Module (antes da Onda 1):** o Orquestrador cria e publica `feature/<module-slug>` a partir de `origin/main` em cada repositório afetado pelo Module.
   - Consultar via MCP itens do Module em `Todo` cujos `Blocked by` estejam `Done`.
   - Delegar itens independentes em paralelo (em worktrees/sub-branches separados), escolhendo provider/modelo conforme [MODEL_ROUTING.md](./MODEL_ROUTING.md). Evitar edições paralelas em arquivos compartilhados (router, DI, `ws_theme.dart`) e **colisão de Flyway na mesma onda** (serializar tasks com migration ou atribuir o número exato `V<nn>` em cada brief). Para contratos novos API ↔ Front, preferir **Onda 1 (API) → Onda 2 (Front)**; se rodarem em paralelo, travar o JSON exato de request/response e códigos de erro no PRD §2.
   - **Higiene de worktrees:** remover cada worktree assim que o commit e o push da sub-branch forem concluídos, evitando worktrees empilhadas.
   - **Revisão por onda (`Hard`) + check visual:** quando os sub-PRs de uma onda estiverem concluídos com CI verde, delegar 1 revisor `Hard` para o lote (`Easy`, `Medium` e `Hard`) em worktree temporária integrada a partir de `origin/feature/<module-slug>` (ver [DELEGATION_BRIEF.md](./DELEGATION_BRIEF.md) §3). Em ondas com mudança visual em `flutter-workshop-front`, o Orquestrador (ou teste temporário não commitado na worktree descartável) captura e apresenta **prints das telas alteradas** (Desktop/Mobile) ao usuário antes do merge em `feature/<module-slug>` (evitando descobrir desvios de layout só no Smoke QA). Apenas PRs com achados voltam para correção; os aprovados já seguem para fechamento e merge em `feature/<module-slug>`.
   - **Escrita exclusiva do Orquestrador no Plane:** apenas o Agente Orquestrador altera status, vincula PRs, comenta decisões ou cria/edita Work Items no Plane. **Exceção:** o workflow de CI `plane-close-on-merge.yml` move para `Done` (e comenta) os Work Items de sub-PRs mergeados em `feature/**`; itens com label `human-gate` ou em `Human Gate / Review` só recebem comentário. Subagentes apenas executam o escopo técnico e devolvem ao Orquestrador: link do PR/branch, status dos testes/CI, indicação de migration Flyway e eventuais desvios ou `human-gate`.
   - Passar ao subagente apenas: o Work Item, o repo alvo e o trecho relevante do PRD.
   - Mover para `In Progress` ao começar. Em caso de divergência ou `human-gate`, parar, comentar no item e acionar o usuário.
   - **Mudança de contrato/regra durante o Module:** tasks internas (bugfix/refactor que não mudam contrato) não tocam na Page do PRD. Se uma nova task ou decisão alterar **contrato, regra de negócio ou critério de aceite**: (1) aprovar via `human-gate` e atualizar a Page do PRD antes de delegar; (2) varrer os Work Items do Module via MCP — `Backlog`/`Todo`: atualizar descrição/*Pronto quando*/`Blocked by` (ou `Cancelled` se obsoleto); `In Progress`: cancelar o subagente e re-delegar com o brief atualizado (em `Human Gate / Review`, pedir ajuste antes do merge); `Done`: **não reabrir** — criar um novo Work Item de ajuste (delta) referenciando o anterior e ajustar `Blocked by`.
4. **Fechamento:** vincular PR com `WORKS-<id>`, aplicar a label `<harness>:<modelo>` do agente principal, registrar o comentário padronizado de execução (e de revisão, se houver outro agente revisor), validar *Pronto quando*, mover para `Human Gate / Review` (quando aplicável) e `Done`. Como o merge de sub-PR em `feature/**` move o item para `Done` automaticamente (workflow `plane-close-on-merge.yml`, template em `templates/`), **checklist obrigatório pré-merge do Orquestrador**: nunca mergear o sub-PR antes de registrar comentário de execução, label `<harness>:<modelo>` e validar *Pronto quando*. Itens `human-gate` são mergeados pelo usuário e movidos para `Done` manualmente após a validação. Para **Work Items avulsos** (PR direto na `main`), como `plane-close-on-merge.yml` só age em `feature/**`, o Orquestrador move manualmente para `Done` após o merge na `main`. No encerramento do Module (antes do Human Gate local), reconciliar a Page do PRD com as decisões registradas nos itens fechados (sem criar task administrativa extra).

## 4. Template de Comentário de Execução

Ao concluir a execução ou revisão de um Work Item, o Orquestrador registra:

```markdown
### Registro de Execução
- **Papel:** Execução *(ou Revisão / Spike)*
- **Harness:** `pi` *(ou `claude-code`, `antigravity`)*
- **Modelo:** `deepseek v4.1 flash 1017` (`effort: max`)
- **Branch / PR:** `<branch>` (#<numero>)
- **Resumo:** <resumo objetivo do que foi entregue ou revisado>
- **Falhas de julgamento (revisão):** <falha → causa> *(ou `nenhuma`)*
- **Sugestões de melhoria (revisão):** <arquivo: texto proposto> *(ou `nenhuma`)*
```
