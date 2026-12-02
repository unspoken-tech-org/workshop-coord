# Política de Git, PRs e Deploys

Aplica-se a `workshop_rest_api` e `flutter-workshop-front` *(política de `e2e-maestro` e `workshop-infra` será definida posteriormente)*.

## 1. Branches e PRs

| Cenário | Branch | PR / Merge | Quem faz merge |
| :--- | :--- | :--- | :--- |
| **Module (padrão)** | `feature/<module-slug>` (a partir de `main`) | 1 PR final para `main` (`--merge`) após validação em QA | **Humano** |
| **Work Item de Module** | `<type>/WORKS-<id>-<slug>` (a partir de `feature/<module-slug>`) | Sub-PR para `feature/<module-slug>` (CI verde) | **Agente** |
| **Work Item avulso / Expand-Contract** | `<type>/WORKS-<id>-<slug>` (a partir de `main`) | PR direto para `main` (`--merge`) | **Humano** |
| **Hotfix com `main` suja** | `fix/WORKS-<id>-<slug>` (a partir de `release/X.Y`) | PR para `release/X.Y` → tag patch → PR de volta na `main` | **Humano** |

### Permissões e Convenções de PR
- **Título do PR:** usar `<type>(WORKS-<id>): <descrição curta>` (ex.: `feat(WORKS-12): adicionar filtro por status`) para vincular automaticamente GitHub ↔ Plane.
- **Permitido ao agente:** abrir PRs, rodar CI e **mergear sub-PRs que não apontem para `main` nem `release/*`** (com CI verde).
- **Proibido sem pedido explícito:** mergear PRs para `main` ou `release/*`, criar/mover/apagar tags `v*`, disparar deploy de **PRD**.

## 2. Múltiplos Modules em Paralelo

- Cada Module vive em sua própria `feature/<module-slug>` cortada da `main`.
- Quando um Module entra na `main`, os demais `feature/*` ativos sincronizam com `git merge origin/main` (**nunca** `rebase` em branch compartilhada).
- **Flyway:** em caso de colisão de versão de migration (`V23`), o segundo Module a entrar na `main` renumera ao sincronizar.
- **QA único:** validar apenas um Module por vez em QA; avisar antes de sobrescrever QA em uso.
- **Dependência entre Modules:** registrar `Blocked by` no Plane e aguardar o primeiro entrar na `main`.

## 3. Fluxo de Deploy (QA e PRD)

1. **Sub-PRs (`feature/<module-slug>`):** apenas CI automatizado (`ci.yml`). Sem deploy de QA por sub-PR.
2. **Validação final em QA (1 vez por Module):**
   - **API:** `workflow_dispatch` em `deploy-api-qa.yml` apontando para `feature/<module-slug>` (sem necessidade de tag `-rc`).
   - **Front (opcional):** rodar localmente a partir de `feature/<module-slug>` apontando para a API de QA.
   - **Human Gate:** validação manual em QA.
3. **Merge na `main` (Humano):**
   - **API entra primeiro** (mantendo contrato aditivo compatível com o Front 1 versão atrás).
   - **Front entra depois.**
4. **Produção (Humano):**
   - **API:** tag `vX.Y.Z` na `main` → `deploy-api-prod.yml` (exige: tag em `main`/`release/*`, `ci.yml` verde, aprovação no Environment `production`, e `allow_migrations=true` se houver Flyway).
   - **Front:** tag `vX.Y.Z` na `main` (com API já em PRD) → publica `/releases/latest`.
5. **Fechamento no Plane:** marcar Work Items/Module como `Done` e registrar a tag no comentário.

## 4. Regras de Segurança de Release

- **Migrations são forward-only:** sempre avisar explicitamente no PR e no release quando houver migration Flyway.
- **Expand/Contract:** quando um Module exigir deploy intermediário, o Work Item de *expand* sai como PR separado direto para `main`, sobe para PRD, e só depois o restante do Module entra.
