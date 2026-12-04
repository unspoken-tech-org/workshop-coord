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
  - Agente (`<harness>:<modelo>`): `opencode:deepseek-v4.1`, `claude-code:opus-5.5`, `antigravity:gemini-4-neon` (indica o agente principal que executou o Work Item)
- **Estimate (Categorias de dificuldade):** `Easy`, `Medium`, `Hard` — o mapeamento de provider/modelo por dificuldade vive em [MODEL_ROUTING.md](./MODEL_ROUTING.md).

## 3. Ciclo de 4 Fases

1. **PRD na Page (`human-gate`):** redigir o rascunho do PRD seguindo [PRD_TEMPLATE.md](./PRD_TEMPLATE.md) e apresentá-lo ao usuário para revisão; **nunca publicar a Page nem criar o Module no Plane antes da aprovação explícita do usuário**. Somente após aprovado, criar a Page e o Module correspondente no Plane.
2. **Quebra em Work Items:** revalidar o PRD contra a `main`, criar Work Items com label de repo, Estimate, *Pronto quando* verificável e relações `Blocked by`.
   - **Task E2E do Module:** criar junto um Work Item `Atualizar flows E2E — <module>` (label `e2e`). Ele é o inventário dos flows afetados: cada Work Item de front/API que declarar "E2E impactado" acrescenta os flows nele (comentário). É executado ao final do Module, com a `feature/**` estável, e fecha com a matriz E2E completa passando contra `feature/<module-slug>`. **Bloqueia o PR do Module para `main`.**
   - **Exceção:** se a quebra afetar um flow usado para validar outro trabalho em andamento, corrigir imediatamente em PR próprio no `e2e-maestro`.
3. **Orquestração:**
   - Consultar via MCP itens do Module em `Todo` cujos `Blocked by` estejam `Done`.
   - Delegar itens independentes em paralelo (em worktrees/sub-branches separados), escolhendo provider/modelo conforme [MODEL_ROUTING.md](./MODEL_ROUTING.md).
   - **Higiene de worktrees:** remover cada worktree assim que o commit e o push da sub-branch forem concluídos, evitando worktrees empilhadas.
   - **Escrita exclusiva do Orquestrador no Plane:** apenas o Agente Orquestrador altera status, vincula PRs, comenta decisões ou cria/edita Work Items no Plane. **Exceção:** o workflow de CI `plane-close-on-merge.yml` move para `Done` (e comenta) os Work Items de sub-PRs mergeados em `feature/**`; itens com label `human-gate` ou em `Human Gate / Review` só recebem comentário. Subagentes apenas executam o escopo técnico e devolvem ao Orquestrador: link do PR/branch, status dos testes/CI, indicação de migration Flyway e eventuais desvios ou `human-gate`.
   - Passar ao subagente apenas: o Work Item, o repo alvo e o trecho relevante do PRD.
   - Mover para `In Progress` ao começar. Em caso de divergência ou `human-gate`, parar, comentar no item e acionar o usuário.
4. **Fechamento:** vincular PR com `WORKS-<id>`, aplicar a label `<harness>:<modelo>` do agente principal, registrar o comentário padronizado de execução (e de revisão, se houver outro agente revisor), validar *Pronto quando*, mover para `Human Gate / Review` (quando aplicável) e `Done`. Como o merge de sub-PR em `feature/**` move o item para `Done` automaticamente (workflow `plane-close-on-merge.yml`, template em `templates/`), **o Orquestrador só mergeia o sub-PR depois de concluir o fechamento** (comentário de execução, label do agente, *Pronto quando*). Itens `human-gate` são mergeados pelo usuário e movidos para `Done` manualmente após a validação. Registrar mudanças de decisão no comentário e na Page do PRD.

## 4. Template de Comentário de Execução

Ao concluir a execução ou revisão de um Work Item, o Orquestrador registra:

```markdown
### Registro de Execução
- **Papel:** Execução *(ou Revisão / Spike)*
- **Harness:** `opencode` *(ou `claude-code`, `antigravity`)*
- **Modelo:** `deepseek v4.1 flash 1017` (`effort: max`)
- **Branch / PR:** `<branch>` (#<numero>)
- **Resumo:** <resumo objetivo do que foi entregue ou revisado>
- **Falhas de julgamento (revisão):** <falha → causa> *(ou `nenhuma`)*
- **Sugestões de melhoria (revisão):** <arquivo: texto proposto> *(ou `nenhuma`)*
```
