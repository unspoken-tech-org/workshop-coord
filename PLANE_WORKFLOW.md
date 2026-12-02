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
- **Estimate (Categorias de dificuldade):**
  - `Easy` → modelos rápidos/econômicos
  - `Medium` → modelo padrão
  - `Hard` → modelo mais capaz **ou** quebrar em itens menores antes de executar

## 3. Ciclo de 4 Fases

1. **PRD na Page:** criar Page seguindo [PRD_TEMPLATE.md](./PRD_TEMPLATE.md) + Module correspondente.
2. **Quebra em Work Items:** revalidar o PRD contra a `main`, criar Work Items com label de repo, Estimate, *Pronto quando* verificável e relações `Blocked by`.
3. **Orquestração:**
   - Consultar via MCP itens do Module em `Todo` cujos `Blocked by` estejam `Done`.
   - Delegar itens independentes em paralelo (em worktrees/sub-branches separados).
   - Passar ao subagente apenas: o Work Item, o repo alvo e o trecho relevante do PRD.
   - Mover para `In Progress` ao começar. Em caso de divergência ou `human-gate`, parar, comentar no item e acionar o usuário.
4. **Fechamento:** vincular PR com `WORKS-<id>`, validar *Pronto quando*, mover para `Human Gate / Review` (quando aplicável) e `Done`. Registrar mudanças de decisão no comentário e na Page do PRD.
