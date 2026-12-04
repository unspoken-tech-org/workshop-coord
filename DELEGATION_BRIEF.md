# Brief de Delegação

Guia para quem delega Work Items a subagentes, especialmente modelos de nível `Easy`/`Medium` (ver [MODEL_ROUTING.md](./MODEL_ROUTING.md)). Copie as seções abaixo para dentro do brief; o subagente não lê este arquivo.

Convenções de código (padrões, utilitários, comandos de setup) **não** entram aqui: ficam no `AGENTS.md` de cada repositório, que o brief manda ler.

## 1. Estrutura obrigatória do brief

1. **Objetivo** em uma frase + Work Item (`WORKS-N`).
2. **Repositório, branch base e destino do PR** — sempre `feature/**` ou o indicado; **nunca `main`**. Não mergear.
3. **Ler antes:** `AGENTS.md` do repositório alvo.
4. **Escopo:** arquivos/pastas permitidos e o que não deve ser tocado.
5. **Critérios de aceite** verificáveis (comportamento observável, não "melhorar X").
6. **Checklist de riscos** aplicável (seção 2).
7. **Testes exigidos** (seção 3).
8. **Comandos de validação** exatos (ex.: `dart format`, `flutter analyze`, `flutter test`).
9. **Formato do relatório** (seção 5).

## 2. Checklist de riscos

Inclua os blocos que se aplicam; o subagente responde cada pergunta no relatório.

- **Estado assíncrono:** e se a operação for disparada duas vezes? E se a tela for fechada no meio? E se uma resposta antiga chegar depois de uma nova? O loader/flag de carregamento sempre assenta?
- **Recarga/refresh de tela:** há formulário, rascunho ou modo edição aberto? O que acontece com ele?
- **Falha de rede/erro:** o valor anterior é mantido ou zerado? O usuário é avisado?
- **Identidade vs conteúdo:** chaves, comparações e caches dependem de identidade de objeto (ex.: `hashCode` de lista) quando deveriam depender de conteúdo?
- **Ciclo de vida:** assinaturas/listeners são cancelados no `dispose`? Há `setState`/notify após descarte?
- **Contrato externo:** formato salvo na API e rotas continuam iguais?
- **E2E impactado:** rodar `grep -rn` em `e2e-maestro/flows` pelos identificadores `Semantics`, rotas, textos e endpoints removidos/alterados. Listar os flows afetados (ou `nenhum`) no PR e no relatório. Não corrigir os flows neste item.

## 3. Testes

- Toda correção de bug tem um teste que **falha sem a correção** — confirmar isso e dizer no relatório.
- Todo estado assíncrono novo tem ao menos um teste de corrida, cancelamento ou erro, além do caminho feliz.
- Preservação de dados do usuário (formulários, rascunhos) é testada quando o item a toca.

## 4. Git

- Antes de enviar para uma branch de PR existente: `gh pr view <n> --json state,headRefName`; se não estiver `OPEN`, parar e relatar.
- Branch presa em outra worktree: criar branch local rastreando a remota, não forçar.
- Commits pequenos, um por mudança/achado.

## 5. Relatório final (pt-BR)

1. O que mudou e por quê.
2. Arquivos alterados.
3. Respostas do checklist de riscos.
4. Testes adicionados, indicando quais falham sem a correção.
5. E2E impactado (flows afetados ou `nenhum`).
6. Saída resumida dos comandos de validação.
7. Última linha: `PR <URL completa>, head <SHA>, checks and reviews <estado>`.

## 6. Revisão

Entregas de agentes `Easy`/`Medium` passam por revisão de um modelo `Hard` antes do `Human Gate / Review`. As correções voltam para um agente com o mesmo brief mais os achados.
