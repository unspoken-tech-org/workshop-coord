# Roteamento de Modelos por Dificuldade

Mapeamento usado pelo **Agente Orquestrador** ao delegar Work Items conforme o campo **Estimate** no Plane (`WORKS`).

| Dificuldade (`Estimate`) | Harness / Provider | Modelo | Effort | Label no Plane | Observações |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **`Easy`** | `opencode` | `deepseek v4.1 flash 1017` | `high` | `opencode:deepseek-v4.1` | Tarefas mecânicas, CRUD simples, ajustes pontuais |
| **`Medium`** | `opencode` | `deepseek v4.1 flash 1017` | `max` | `opencode:deepseek-v4.1` | Features padrão, integrações, testes |
| **`Hard`** | `claude-code` | `opus 5.5` | `medium` | `claude-code:opus-5.5` | Arquitetura, migrations complexas, regras críticas — avaliar quebra em itens menores antes de delegar |
| **Orquestração** | `antigravity` | `gemini-4-neon` | — | `antigravity:gemini-4-neon` | Apenas coordenação, documentação e atualização do Plane — **só executa Work Items/Spikes se o usuário pedir explicitamente**; caso contrário, delega tudo conforme o `Estimate` |

## Regras de Uso

- Consultar este arquivo antes de delegar subagentes e montar o brief conforme [DELEGATION_BRIEF.md](./DELEGATION_BRIEF.md).
- **Classificar como `Hard`** (ou quebrar em itens menores com escopo fechado) mudanças em concorrência/estado assíncrono, ciclo de vida de widgets, navegação ou estado global.
- Modelos `Easy`/`Medium` executam decisões já tomadas no brief; não delegar a eles escolhas de arquitetura.
- **Revisão obrigatória:** entregas de `Easy`/`Medium` são revisadas por um modelo `Hard` antes do `Human Gate / Review`.
- **Delegação obrigatória:** o Agente Orquestrador **não executa** Work Items (incluindo Spikes), salvo quando o usuário pedir explicitamente; ele delega toda execução técnica/pesquisa conforme o `Estimate` e mantém a coordenação, documentação e escrita no Plane.
- Se um modelo listado estiver indisponível ou sem cota, avisar o usuário antes de trocar.
- Para tarefas de **revisão de código / segurança**, usar no mínimo o nível `Medium` (ou o mesmo nível da tarefa).
- **Registro no Plane:** aplicar no Work Item a label `<harness>:<modelo>` do agente principal que executou a tarefa e registrar um comentário de execução padronizado (ver [PLANE_WORKFLOW.md](./PLANE_WORKFLOW.md)). Se o harness/modelo usado ainda não tiver label no Plane (inclusive quando o usuário escolher um modelo fora desta tabela), **criar a label na hora, sem pedir confirmação** (a regra de perguntar antes de criar vale para Work Items, não para labels), e aplicá-la. Padrão de nome: `<harness>:<modelo>` em minúsculas, modelo sem data/sufixo de versão interna (ex.: `claude-code:haiku-5.5`, `opencode:deepseek-v4.1`). Nunca deixar o Work Item sem label de modelo por falta dela.
