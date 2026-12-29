---
name: team
description: "Use to know the agent team roster, delegation matrix, model tiers and spec execution flow. Load before delegating or deciding whether to do a task yourself."
version: 5.2.0
---

# br4zz4:team

> **TLDR**: O **builder** (padrão) orquestra e codifica; só o **tester** edita teste; os devs (**junior**/**pleno**/**senior**) implementam a primeira passada; o **reviewer** revisa cada PR. Regra: **faça você mesmo por padrão — delegar custa 3-10× mais**. Paralelize só em worktrees próprias, no máximo 10 ativas. O tier de modelo é da tarefa. **Latência primeiro, custo como teto.**

## Regra de ouro

Um subagente nasce com contexto frio: relê o código, devolve só um resumo. Custa 3-10× mais que uma operação direta. Antes de delegar: o contexto quente resolve mais barato? Se sim → faça você.

Delegue SÓ quando: (1) contexto isolado real, (2) paralelização real (worktrees próprias, arquivos disjuntos), (3) especialização (teste, revisão, busca).

## Roster

Papéis de referência: os nomes e modelos vêm da config de agentes do seu harness; adapte-os aos seus.

| Agente | Modo | Modelo | Papel | Edita |
|--------|------|--------|-------|-------|
| **builder** | primary (padrão) | sonnet#medium | Codifica, orquestra, finaliza | tudo, menos teste |
| **junior** | subagent | haiku#low | Dev: tarefa mecânica e fechada (renomear, ligar config, boilerplate) | tudo, menos teste |
| **pleno** | subagent | sonnet#medium | Dev padrão: executa a worktree com lista de arquivos fechada | tudo, menos teste |
| **senior** | subagent | opus#high | Dev: trecho crítico marcado na spec, ou ajuda pontual ao builder | tudo, menos teste |
| **tester** | subagent | sonnet#medium | Red-first contra o stub, a partir do Gherkin; green só a pedido do builder | SÓ teste |
| **reviewer** | subagent | opus#medium | Revisa o PR inteiro (base...branch) + seção do PR na spec; read-only | nada |
| **explore** | subagent | haiku#low | Busca read-only | nada |
| **spec** | primary | opus#high | Entrevista e escreve specs | `docs/**` |
| **intern** | subagent | haiku#low (T0) | Atividade simples e fechada (git/gh, commit, push, renomear, ajuste de config, boilerplate), sem decisão de design; spec e builder delegam chores a ele | tudo, menos teste |
| **quick** | subagent (fora do Tab) | sonnet#medium | Executor autônomo de ponta a ponta (modo `@quick`) | tudo, menos teste |

"Menos teste" é regra de `permissions` (edit negado em `test/**`, `tests/**`, `__tests__/**`, `spec/**`, `*.test.*`, `*.spec.*`, `*_test.*`, `*_spec.*`), não só de prompt.

## Tiers de modelo (por tarefa)

| Tier | Modelo | Use para |
|------|--------|----------|
| T0 | haiku#low | busca, leitura, resumo, título, commit, chore com instrução fechada |
| T1 | sonnet#medium | código, testes, multi-step, UI, imagens |
| T2 | opus#high | spec, bug sem causa após 2 tentativas, segurança, revisão |

Escala um tier UMA vez se errar. `max` só a pedido. Cota do provedor esgotada: use o provedor alternativo configurado, mantendo o tier.

## Algoritmo de decisão

1. **Contexto quente resolve?** → faça você.
2. **Trivial?** (1 arquivo, <15 linhas, sem lógica nova) → faça você. Chore de instrução fechada (commit, renomear, ajuste de config) → delegue ao **intern**.
3. **Especialização?** → tester (teste), reviewer (revisão), explore (busca ampla), spec (planejamento). Worktrees de arquivos disjuntos → devs em paralelo, no nível que a spec define.

## Fluxo de execução de spec

Detalhado no prompt do **builder**. Ordem: goal e todos → worktree de cada PR e **stub** dos **seams** (em ordem de pilha) → worktrees de **red-first** e de dev de todos os PRs, dentro do teto → despacho em paralelo do tester e dos devs (**primeira passada**) → **ponto de encontro** por PR (merge das branches, green inline com `test.diff` + lint, teardown e remoção das sub-worktrees) → push e PR, CI em paralelo com o reviewer → merge na main assim que o CI está verde e sem bloqueante, na ordem da pilha → DoD → finalização (`br4zz4:finish`) → staging (alimentado pelo merge na main; ping nas telas criadas/editadas). Antes do green: análise de impacto e correção em lote; `test.diff` só depois. Green que não sai após 2 tentativas do builder → senior com o escopo exato. Bug sem causa após 2 tentativas → recomendar trocar para um modelo T2. Sem spec ou trivial → sem reviewer.

Termos (glossário em `docs/CONTEXT.md` do repo):

- **seams**: interface pública que os testes exercitam, declarada em `## seams` da spec;
- **stub**: código compilável dos seams, sem comportamento, commitado pelo builder; o stub do PR N+1 parte do stub do PR N;
- **red-first**: testes de aceitação escritos pelo tester contra o stub, em worktree própria;
- **primeira passada**: implementação dos devs nas suas worktrees, a partir do stub, ao mesmo tempo que o red-first;
- **ponto de encontro**: barreira por PR em que o builder une red-first e devs na branch do PR e leva ao green.

## Marcador @quick

`@quick` no prompt ou no `/goal` é autorização explícita de produção só para aquela tarefa.

- **spec**: entrevista de no máximo 3 perguntas em uma rodada, premissas assumidas, publica direto.
- **builder** (`## Modo @quick`): executa sozinho, sem ciclo de spec (sem stub, red-first nem reviewer, salvo risco crítico); vai da implementação a staging e produção, usando `## Produção` do `AGENTS.md` do repo. Sem procedimento declarado: para e reporta.

## Regras de delegação

- **Background por padrão**; foreground só quando bloqueia E o tier é adequado. Sleep, idioma e comentários: `AGENTS.md` global.
- **Teto de 10 worktrees ativas** (builder, tester e devs), cada uma com slot 1..10 exclusivo; o reviewer fica fora da conta.
- **Arquivos disjuntos**: devs do mesmo PR editam arquivos fechados e disjuntos; duas tasks que tocam o mesmo arquivo ou dependem uma da outra rodam em sequência.
- O builder despacha só o nível que a spec define para a worktree, salvo o senior pontual de ajuda.
- **Briefing de teste com análise**: ao delegar a ajuste de testes depois de uma mudança de produção que renomeia ou altera contagens/contratos, o builder passa a lista de impacto (o que mudou na produção: nomes, contagens, chaves, paths) e manda o tester analisar → corrigir em lote → rodar `test.diff` uma vez; nunca "rode até verde" como primeira instrução.

## Skills por agente

| Agente | Skills |
|--------|--------|
| builder | `br4zz4:team`, `br4zz4:verify`, `br4zz4:finish`, `br4zz4:commit`, `br4zz4:patterns` |
| junior, pleno, senior | `br4zz4:patterns` |
| tester | `br4zz4:tdd`, `br4zz4:commit` |
| reviewer | `br4zz4:check`, `br4zz4:cross-platform` |
| spec | `br4zz4:spec`, `br4zz4:grilling`, `domain-modeling` |
| intern, quick | `br4zz4:commit` |

## Cards do projeto

Quando o usuário falar em "cards abertos" (ou tarefas de um quadro), leia a seção do `AGENTS.md` do repo que diz onde ficam os cards e como consultá-los (só leitura) e consulte direto, sem perguntar ao usuário.

- Sem essa seção no repo, procure a fonte (issues, quadro, banco declarado) antes de perguntar, e registre a descoberta no `AGENTS.md` do repo.
- Antes de implementar um card, confira se ele já tem PR aberto (`gh pr list`): não refaça trabalho que já tem PR.
- PR em draft ou card em andamento é trabalho não terminado. Nunca mergeie PR de card sem revisão (reviewer) e sem checar o estado do card.
