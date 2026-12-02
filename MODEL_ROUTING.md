# Roteamento de Modelos por Dificuldade

Mapeamento usado pelo **Agente Orquestrador** ao delegar Work Items conforme o campo **Estimate** no Plane (`WORKS`).

| Dificuldade (`Estimate`) | Provider | Modelo | Effort | Observações |
| :--- | :--- | :--- | :--- | :--- |
| **`Easy`** | `opencode` | `deepseek v4.1 flash 1017` | `high` | Tarefas mecânicas, CRUD simples, ajustes pontuais |
| **`Medium`** | `opencode` | `deepseek v4.1 flash 1017` | `max` | Features padrão, integrações, testes |
| **`Hard`** | `claude` | `opus 5.5` | `medium` | Arquitetura, migrations complexas, regras críticas — avaliar quebra em itens menores antes de delegar |

## Regras de Uso

- Consultar este arquivo antes de delegar subagentes.
- Se um modelo listado estiver indisponível ou sem cota, avisar o usuário antes de trocar.
- Para tarefas de **revisão de código / segurança**, usar no mínimo o nível `Medium` (ou o mesmo nível da tarefa).
