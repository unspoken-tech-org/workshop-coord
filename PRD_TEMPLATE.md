# PRD — <Título da Feature / Iniciativa>

- **Module no Plane:** `<nome-do-module>`
- **Repositórios afetados:** `workshop_rest_api`, `flutter-workshop-front` *(ajustar conforme necessário)*
- **Status:** Rascunho | Em revisão | Aprovado

---

## 1. Objetivo e Contexto
> Qual problema estamos resolvendo e por que agora? (2–5 linhas)

## 2. Regras de Negócio e Contratos
> Endpoints, payloads, estados, validações, regras de permissão, impactos em banco/Flyway.
> - **Compatibilidade API → Front:** a API sempre sobe primeiro; manter contrato **aditivo** compatível com o Front 1 versão atrás. Se houver mudança incompatível, explicitar o plano de *expand/contract* (com Work Item de *expand* separado).

## 3. Fora de Escopo
> O que explicitamente **não** será feito neste Module.

## 4. Critérios de Aceite Globais
- [ ] Critério verificável 1
- [ ] Critério verificável 2
- [ ] Novos flows E2E necessários: `<listar fluxos críticos novos ou "nenhum">`
- [ ] Validação manual em QA aprovada (`human-gate`)
