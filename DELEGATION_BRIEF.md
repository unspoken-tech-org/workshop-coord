# Brief de Delegação

Para o **coordenador**. O subagente nunca lê este arquivo: recebe só o brief concreto que o coordenador monta a partir dele.

Camadas: **axiomas** (aqui) → **template por tipo** ([briefs/](./briefs/)) → **brief concreto** (perguntas e cenários de teste da tarefa). Fatos de código ficam no `AGENTS.md` de cada repo; procedimento (branches, estados, PR) em [GIT_AND_DEPLOY.md](./GIT_AND_DEPLOY.md) e [PLANE_WORKFLOW.md](./PLANE_WORKFLOW.md). O que um script verifica sai daqui.

## 1. Axiomas de julgamento (máx. 8)

Cada axioma traz o caso real que o originou. Caso novo: vira exemplo de um axioma existente; só vira axioma se nenhum cobrir. Lista cheia → fundir ou cortar.

1. **Todo estado assíncrono assenta.** Disparo duplo, tela fechada no meio, resposta antiga chegando depois — o carregamento termina e o resultado é o da última intenção. *Ex.: PR front#93, `refresh()` durante `reload()` deixava o loader eterno.*
2. **Dado do usuário não é descartado por efeito colateral.** Recarga, navegação ou erro não apagam formulário, rascunho ou seleção. *Ex.: PR front#93, refresh ao voltar sobrescrevia a edição do aparelho e os telefones secundários.*
3. **Falha preserva o último estado válido.** Erro transitório não zera o que já estava carregado. *Ex.: PR front#93, falha na releitura escondia o template do modal PRONTO.*
4. **Identidade é por conteúdo.** Chaves, comparações e caches não dependem de identidade de objeto. *Ex.: PR front#93, `ValueKey(phones.hashCode)`.*
5. **Contrato externo é invariante salvo decisão explícita.** Formato salvo na API, rotas e identificadores usados por E2E não mudam sem estar no brief; mudança declarada vira "E2E impactado". *Ex.: PR front#94 removeu `body.badge.*` usados pelo flow f26.*
6. **Comportamento só existe se um teste o prova.** Correção vem com teste que falha sem ela.
7. **Decisão de arquitetura é do coordenador.** O brief entrega a decisão tomada; o subagente executa.

## 2. Montagem do brief

1. Escolher o template do tipo em [briefs/](./briefs/) (sem template → partir dos axiomas).
2. Para cada axioma aplicável, escrever **perguntas concretas** sobre os arquivos da tarefa.
3. Escrever os **cenários de teste de aceite** (nome + comportamento esperado). Obrigatório: o subagente implementa até eles passarem e pode acrescentar outros.
4. Preencher escopo (arquivos permitidos/proibidos), branch base/destino, comandos de validação e formato de relatório do template.
5. **Primeiro passo obrigatório:** sincronizar a base antes de editar (`git fetch && git merge origin/<base>`) e resolver conflito antes de tocar código. Conflito de base já custou duas rodadas de subagente no mesmo Work Item.
6. **Fechar o brief com o que a máquina verifica:** a saída de `bash e2e-maestro/scripts/e2e-impactado.sh <base>..HEAD <repo-front>` (nunca `grep` manual em `flows/`) e a última linha do relatório `PR <URL>, head <SHA>, checks and reviews <estado>, model <harness:modelo> effort <n>`. O par modelo/effort é o que permite conferir depois a label `<harness>:<modelo>` e o registro de execução no Plane ([PLANE_WORKFLOW.md](./PLANE_WORKFLOW.md) §4).

## 3. Revisão

Entregas `Easy`/`Medium` são revisadas por modelo `Hard` antes do `Human Gate / Review`. O brief do revisor recebe o brief original **e a saída de `e2e-impactado.sh` do PR** (confere se os flows listados foram registrados na task E2E do Module) e pede, além dos achados de código:

**Falhas de julgamento** — só com evidência (achado concreto → decisão do modelo que levou a ele), classificadas por causa:

| Causa | Onde corrigir |
| :--- | :--- |
| Brief incompleto (coordenador não decompôs o axioma) | template do tipo ou este arquivo |
| Convenção não documentada | `AGENTS.md` do repo |
| Limite do modelo (estava no brief e errou) | [MODEL_ROUTING.md](./MODEL_ROUTING.md) |
| Verificável por máquina | script em `scripts/` |
| Pontual | nada |

**Sugestões de melhoria** — arquivo + texto proposto, ou `nenhuma`. O revisor não edita o `workshop-coord`: o coordenador registra no comentário de revisão do Work Item e propõe a mudança ao usuário quando a causa se repete ou é grave. Correções voltam ao agente com o mesmo brief + achados.
