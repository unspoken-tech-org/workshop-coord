# Template — Back: endpoint / regra / migration

Copiar, preencher os `<...>` e apagar o que não se aplica.

**Objetivo:** <uma frase> — `WORKS-<id>`
**Repo:** `workshop_rest_api` · base `<feature/...>` · PR para `<feature/...>` (nunca `main`, não mergear)
**Ler antes:** `AGENTS.md` e `CONVENTIONS.md` do repo
**Escopo:** pode alterar `<arquivos/pacotes>`; não alterar `<arquivos/pacotes>`
**Antes de começar:** `git fetch && git merge origin/<base>`; resolver conflito antes de editar.
**Decisões já tomadas:**
- **Contrato HTTP:** `<método, rota, JSON exato de request/response, códigos de sucesso e erro>`
- **Compatibilidade API → Front:** aditiva (compatível com Front 1 versão atrás) *(ou plano explícito de expand/contract)*
- **Permissões / roles:** `<roles permitidas e resposta esperada para não autorizado>`
- **Flyway:** `<nenhuma | criar V<nn>__<slug>.sql | alterar migration existente do Module (ainda não em PRD)>` *(nunca editar migration já aplicada em PRD)*

**Perguntas a responder no relatório:**
- O contrato mantém compatibilidade aditiva com o Front 1 versão atrás?
- Como acessos sem permissão/role são bloqueados e qual status/body retornam?
- Em reenvio/concorrência ou falha no meio da operação, a transação e o estado no banco permanecem consistentes?
- Houve migration Flyway? Qual arquivo/versão e ela respeita a regra de Module não publicado vs PRD?
- Alguma rota, campo de resposta ou código de erro existente mudou (impactando `e2e-maestro`)? *(Se sim, listar em "E2E impactado".)*

**Cenários de teste de aceite:**
- <sucesso>: <requisição válida> → <status e payload esperados + efeito persistido>
- <validação>: <payload/parâmetro inválido> → <4xx e código/mensagem esperados>
- <permissão>: <usuário sem role> → <401/403 esperado>
- <concorrência/erro>: <reenvio ou falha intermediária> → <estado consistente / rollback>
- <compatibilidade>: <cliente enviando/lendo formato anterior> → <continua funcionando>

**Validação:** `./gradlew spotlessApply && ./gradlew check && ./gradlew :apps:api:test :apps:api:integrationTests`

**Relatório (pt-BR):** mudanças; arquivos; respostas às perguntas; testes (quais falham sem a correção); indicação de migration Flyway (`sim: <arquivo>` ou `não`); E2E impactado; saída dos comandos; última linha `PR <URL>, head <SHA>, checks and reviews <estado>, model <harness:modelo> effort <n>`.
