# AGENTS.md — Central de Coordenação (`workshop-coord`)

Ponto de entrada para agentes orquestradores e subagentes que atuam no workspace `workshop-fe-be`.

## Mapa de Repositórios

| Repositório | Escopo | Label no Plane | Regras locais |
| :--- | :--- | :--- | :--- |
| `workshop_rest_api` | Backend (Spring Boot / Java / Flyway) | `backend` | `workshop_rest_api/AGENTS.md` |
| `flutter-workshop-front` | Frontend (Flutter Desktop/Mobile) | `frontend` | `flutter-workshop-front/AGENTS.md` |
| `e2e-maestro` | Testes E2E (Maestro) | `e2e` | *(política de PR a definir)* |
| `workshop-infra` | Infraestrutura / Terraform | `infra` | *(política de PR a definir)* |

> **Separação de responsabilidades:** regras técnicas específicas de cada stack vivem no `AGENTS.md` do respectivo repositório. Regras transversais de fluxo, Plane, Git e Deploy vivem aqui em `workshop-coord/`.

## Guias Operacionais

- **[PLANE_WORKFLOW.md](./PLANE_WORKFLOW.md)** — como usar o Plane (`WORKS`), estados, labels, dificuldade e orquestração em 4 fases.
- **[GIT_AND_DEPLOY.md](./GIT_AND_DEPLOY.md)** — política de branches por Module, permissões de merge, Modules em paralelo e fluxo de deploy (QA / PRD).
- **[PRD_TEMPLATE.md](./PRD_TEMPLATE.md)** — template padrão para Pages de PRD no Plane.

## Regras de Ouro

1. **Código atual na `main` sempre vence** qualquer documento, Page ou Work Item desatualizado. Revalide antes de implementar.
2. **Economia de contexto:** leia apenas o escopo da tarefa atual. Ao delegar para subagentes, passe apenas o Work Item, o repositório alvo e o trecho relevante do PRD.
3. **Portão humano (`human-gate`):** nunca avance sem confirmação explícita do usuário em validações de QA, merges para `main`/`release/*`, criação de tags `v*`, deploys de PRD ou decisões de produto/visuais.
4. **Plane é a fonte única de estado:** mantenha `In Progress`, `Human Gate / Review`, `Done` e comentários de decisão atualizados via MCP.
