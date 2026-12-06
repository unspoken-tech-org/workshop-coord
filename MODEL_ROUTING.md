# Roteamento de Modelos por Dificuldade

Mapeamento usado pelo **Agente Orquestrador** ao delegar Work Items conforme o campo **Estimate** no Plane (`WORKS`).

| Dificuldade (`Estimate`) | Harness / Provider | Modelo | Effort / Thinking | Label no Plane | Observações |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **`Easy`** | `pi` | `deepseek v4.1 flash 1017` | `thinking: high` | `pi:deepseek-v4.1` | Tarefas mecânicas, CRUD simples, ajustes pontuais |
| **`Medium`** | `pi` | `deepseek v4.1 flash 1017` | `thinking: max` | `pi:deepseek-v4.1` | Features padrão, UI com layout fechado no brief, integrações, testes |
| **`Hard` (escopo fechado)** | `pi` | `deepseek v4.1 flash 1017` | `thinking: max` | `pi:deepseek-v4.1` | Concorrência, estado assíncrono e regras complexas quando o brief entrega decisões e cenários de aceite fechados (sempre seguido de revisão `Hard` por onda) |
| **`Hard` (arquitetural / revisão / escalonamento)** | `claude-code` | `opus 5.5` | `effort: medium` | `claude-code:opus-5.5` | **Revisão obrigatória por onda**, decisões arquiteturais abertas, refactors cross-cutting, migrations destrutivas, ou escalonamento após 2 rodadas de review |
| **Orquestração** | `antigravity` | `gemini-4-neon` | — | `antigravity:gemini-4-neon` | Apenas coordenação, documentação e atualização do Plane — **só executa Work Items/Spikes se o usuário pedir explicitamente**; caso contrário, delega tudo conforme o `Estimate` |

## Regras de Uso

- Consultar este arquivo antes de delegar subagentes e montar o brief conforme [DELEGATION_BRIEF.md](./DELEGATION_BRIEF.md).
- **Classificar como `Hard`** (ou quebrar em itens menores com escopo fechado) mudanças em concorrência/estado assíncrono, ciclo de vida de widgets, navegação ou estado global. Se o brief fechar todas as decisões e cenários de aceite, pode delegar ao `pi` (`deepseek v4.1 flash 1017`, `thinking: max`); se houver decisão arquitetural aberta, impacto cross-cutting ou migration destrutiva, delegar direto ao `claude-code` (`opus 5.5`, `effort: medium`).
- Modelos `pi` executam decisões já tomadas no brief; não delegar a eles escolhas abertas de arquitetura ou layout/UX.
- **Revisão obrigatória por onda (`claude-code` / `opus 5.5`):** todos os sub-PRs de uma onda (`Easy`, `Medium` e `Hard`) são revisados em lote por `claude-code` / `opus 5.5` (`effort: medium`) em worktree temporária integrada a partir de `feature/<module-slug>` antes do merge em `feature/<module-slug>` e do `Human Gate / Review` (ver [DELEGATION_BRIEF.md](./DELEGATION_BRIEF.md)).
- **Delegação obrigatória:** o Agente Orquestrador **não executa** Work Items (incluindo Spikes), salvo quando o usuário pedir explicitamente; ele delega toda execução técnica/pesquisa conforme o `Estimate` e mantém a coordenação, documentação e escrita no Plane.
- Se um modelo listado estiver indisponível ou sem cota, avisar o usuário antes de trocar.
- Para tarefas avulsas de **revisão de código / segurança** (fora de onda), usar também `Hard` (`claude-code` / `opus 5.5`, `effort: medium`).
- **Registro no Plane:** aplicar no Work Item a label `<harness>:<modelo>` do agente principal que executou a tarefa e registrar um comentário de execução padronizado (ver [PLANE_WORKFLOW.md](./PLANE_WORKFLOW.md)). Se o harness/modelo usado ainda não tiver label no Plane (inclusive quando o usuário escolher um modelo fora desta tabela), **criar a label na hora, sem pedir confirmação** (a regra de perguntar antes de criar vale para Work Items, não para labels), e aplicá-la. Padrão de nome: `<harness>:<modelo>` em minúsculas, modelo sem data/sufixo de versão interna (ex.: `claude-code:haiku-5.5`, `pi:deepseek-v4.1`). Nunca deixar o Work Item sem label de modelo por falta dela.
