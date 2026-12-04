# AGENTS.md — Central de Coordenação (`workshop-coord`)

Ponto de entrada para agentes orquestradores e sessões multi-repositório no workspace `workshop-fe-be`.

## Mapa de Repositórios

| Repositório | Escopo | Label no Plane |
| :--- | :--- | :--- |
| `workshop_rest_api` | Backend (Spring Boot / Java / Flyway) | `backend` |
| `flutter-workshop-front` | Frontend (Flutter Desktop/Mobile) | `frontend` |
| `e2e-maestro` | Testes E2E (Maestro) | `e2e` |
| `workshop-infra` | Infraestrutura / Terraform | `infra` |
| `workshop-coord` | Coordenação, fluxo Plane e política Git/Deploy | — |

## Guias Operacionais (ler sob demanda)

Não carregue estes arquivos por padrão; leia apenas o necessário para a tarefa atual:

- **[PLANE_WORKFLOW.md](./PLANE_WORKFLOW.md)** — ler ao criar/refinar PRDs, quebrar Modules em Work Items ou orquestrar fila/dependências no Plane (`WORKS`).
- **[MODEL_ROUTING.md](./MODEL_ROUTING.md)** — ler ao delegar subagentes para escolher provider/modelo conforme a dificuldade (`Estimate`) do Work Item.
- **[DELEGATION_BRIEF.md](./DELEGATION_BRIEF.md)** — ler ao escrever o brief de um subagente (axiomas, montagem, revisão).
- **[briefs/](./briefs/)** — templates de brief por tipo de tarefa (ex.: `front-tela-estado.md`).
- **[GIT_AND_DEPLOY.md](./GIT_AND_DEPLOY.md)** — ler ao criar branches, abrir/mergear PRs, coordenar Modules em paralelo ou preparar deploys de QA/PRD.
- **[PRD_TEMPLATE.md](./PRD_TEMPLATE.md)** — ler apenas ao redigir uma nova Page de PRD no Plane.
- **[templates/](./templates/)** — fonte canônica de arquivos replicados nos repos (ex.: `plane-close-on-merge.yml`); ao alterar, copiar igual para o `.github/workflows/` de cada repo.

## Regras de Ouro

1. **Código atual na `main` sempre vence** qualquer documento, Page ou Work Item desatualizado. Revalide antes de implementar.
2. **Economia de contexto:** leia apenas o escopo da tarefa atual. Ao delegar para subagentes, passe apenas o Work Item, o repositório alvo e o trecho relevante do PRD.
3. **Portão humano (`human-gate`):** nunca avance sem confirmação explícita do usuário em publicação de PRDs no Plane, validações de QA, merges para `main`/`release/*`, criação de tags `v*`, deploys de PRD ou decisões de produto/visuais.
4. **Plane é a fonte única de estado:** mantenha `In Progress`, `Human Gate / Review`, `Done` e comentários de decisão atualizados via MCP (exceção: o CI move para `Done` itens de sub-PRs mergeados em `feature/**`; ver [PLANE_WORKFLOW.md](./PLANE_WORKFLOW.md)). Se não houver Work Item associado à tarefa, pergunte antes de criar.
