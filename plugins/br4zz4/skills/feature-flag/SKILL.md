---
name: feature-flag
description: Use when planning, splitting, implementing or reviewing a large change, or work delivered in several stories or pull requests, to decide whether it goes behind a feature flag and how to ship, turn on and remove the flag.
version: 1.0.0
---

# br4zz4:feature-flag

> **TLDR**: Toda story entra em produção sozinha sem quebrar nada, mesmo sem ninguém usando ainda. Mudança grande vai atrás de flag: nasce desligada, liga quando o conjunto está pronto e é removida numa story já planejada.

## A regra

Cada story (ou PR) pode ir para produção **no momento do merge**, sem depender da próxima:

- o que já funcionava continua igual;
- o que é novo está completo e testado, ainda que ninguém o alcance;
- nada fica quebrado nem pendente: sem botão que não faz nada, sem tela pela metade, sem `TODO` que a próxima story "resolve".

Flag **esconde trabalho pronto**. Não é licença para subir trabalho pela metade.

## Precisa de flag?

Decida antes de escrever código e registre a resposta no plano.

| Situação | Flag |
|---|---|
| Troca ou liga uma área inteira (tela principal, cobrança, login, fluxo central) | sim |
| O resultado só faz sentido depois de várias stories, e alguma delas aparece para quem usa | sim |
| Precisa ligar aos poucos, ou desligar sem deploy se der errado | sim |
| Aditivo e inalcançável até a última story ligar (serviço sem chamador, rota sem link e protegida) | não, declare o motivo |
| Correção de bug, texto, estilo ou refactor pequeno, reversível com um revert | não, declare o motivo |

Na dúvida em mudança grande, use flag.

## Como ligar no código

1. **Ferramenta:** use o mecanismo de flag que o projeto já tem. Sem nenhum, proponha o mais simples que atende (configuração ou variável de ambiente; biblioteca só se precisar ligar por usuário, grupo ou percentual) e confirme antes de adicionar dependência.
2. **Nasce desligada** em todos os ambientes. Flag ausente ou ilegível vale desligada.
3. **Desligada = comportamento de hoje**, igual. Não basta esconder o link: rota, job, evento e escrita nova também ficam atrás dela.
4. **Poucos pontos de decisão**, na entrada da funcionalidade. Não espalhe o mesmo `if` por várias camadas.
5. **Nome** que diz o que liga (`new_checkout`, não `flag_2`), com quem pode ligar e para quem (todos, um grupo, um percentual).
6. **Teste os dois estados** enquanto a flag existir.

## Flag não protege banco nem contrato

Mudança de schema, de dado ou de API pública vale para todo mundo, ligada ou não. Faça em passos compatíveis:

1. **expandir:** adicione o novo sem tirar o antigo (coluna opcional, campo novo, rota nova);
2. **migrar:** passe a escrever e ler o novo, preenchendo o que já existe;
3. **contrair:** remova o antigo só quando nada mais o usa, depois de a flag sair.

## Ligar e remover

A flag é temporária. Quando ela nasce, o plano já contém as duas stories:

- **ligar:** quando o conjunto está pronto e validado com a flag ligada fora do público geral;
- **remover:** depois de estável, apaga a flag, o caminho antigo, os testes do estado desligado e o que só servia à transição.

O trabalho maior só está concluído com a flag removida. Sem a story de remoção, o plano está incompleto. Flag permanente (plano pago, permissão, configuração do cliente) não é feature flag: trate como regra de negócio.

## No plano

```
Flag: `<nome>`, ligada por <quem> para <quem>
Desligada: <o que se vê e o que roda>
Liga em: <story>
Sai em: <story>
```

Sem flag: `Flag: não, porque <motivo>`.

## Revisão

Reprove quando:

- mudança grande sem flag e sem motivo registrado;
- com a flag desligada, algo muda para quem usa (inclui migração que quebra o código antigo);
- só um dos estados tem teste;
- há flag sem story de remoção;
- a story só funciona depois que outra for para produção.
