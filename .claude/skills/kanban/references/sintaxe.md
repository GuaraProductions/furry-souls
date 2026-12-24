# Sintaxe dos cartões

Os cartões são escritos em português (pt-BR). Nomes de código, comandos de chat
(`!gancho`), caminhos e trechos de log ficam como estão.

Índice: [título](#título) · [história](#história) · [bug](#bug) ·
[funcionalidade](#funcionalidade) · [notas](#notas) · [prioridade](#prioridade)

## Título

- Até 70 caracteres.
- Formato `<objeto>: <o que acontece ou o que se quer>`.
- Sem o tipo no título. A etiqueta já diz o tipo.

| Bom | Ruim |
|---|---|
| `gancho: puxar caixa de item com a corda` | `[História] Melhorias no gancho` |
| `turnos: jogo trava quando o atirador se mata` | `bug no turno` |

## Papéis

Use um destes: `jogador`, `desenvolvedor`. Inimigo e chefe não são papéis: descreva
quem percebe o comportamento deles.

## Gherkin

Palavras-chave: `Cenário:`, `Dado`, `Quando`, `Então`, `E`. Cada cenário precisa
de `Dado`, `Quando` e `Então`. O `Então` descreve algo observável: tela, chat,
log ou teste. "Funciona bem" não é observável.

Escreva os cenários dentro de um bloco ```` ```gherkin ````.

## História

````markdown
## História
Como espectador, quero puxar um item distante com `!gancho`, para pegá-lo sem gastar o turno.

## Critérios de aceitação
```gherkin
Cenário: gancho acerta um item
  Dado que é o meu turno e tenho 1 carga de gancho
  Quando envio `!gancho` com a mira em um item no alcance
  Então o item é puxado até o meu tanque
  E o turno continua

Cenário: gancho erra
  Dado que é o meu turno e tenho 1 carga de gancho
  Quando envio `!gancho` sem alvo no alcance
  Então a corda recolhe vazia
  E continuo com 1 carga
```

## Tarefas
- [ ] Componente `GrappleHook`
- [ ] Teste GUT do reembolso da carga

## Fora do escopo
- Puxar tanques inimigos

## Referências
- `docs/grappling-hook.md`
````

Obrigatórias: `História`, `Critérios de aceitação`. As outras são opcionais:
apague a seção se não houver conteúdo.

## Bug

````markdown
## Resumo
O turno não avança quando o atirador morre com o próprio tiro.

## Passos para reproduzir
1. Inicie uma partida Deathmatch com respawn infinito.
2. No seu turno, atire para baixo com a bazuca.

## Resultado esperado
O turno passa para o próximo jogador.

## Resultado atual
O mesmo jogador continua com o turno.

## Critérios de aceitação
```gherkin
Cenário: auto-eliminação encerra o turno
  Dado uma partida Deathmatch com respawn infinito
  Quando o jogador da vez morre com o próprio tiro
  Então o próximo jogador recebe o turno em até 3 segundos
```

## Evidências
- `game/manager/turn_manager.gd:120`
- Log `logs/<arquivo>.log`: as linhas relevantes, sem nomes de espectadores

## Ambiente
- Commit `56e4b39`, branch `main`, modo Deathmatch, mapa Colinas Verdes
````

(No cartão real, troque `<arquivo>` pelo nome do log. O validador rejeita `<...>`
fora de crases.)

Obrigatórias: todas menos `Ambiente`. Escreva só o que foi observado. Se não
reproduziu, diga em `Resumo`: `Não reproduzido; visto no log.` Hipótese de causa
vai numa seção `## Hipótese`, separada dos fatos.

## Funcionalidade

Agrupa histórias (sub-issues). O progresso é a contagem de sub-issues fechadas.

````markdown
## Objetivo
Dar mobilidade aos tanques presos em buracos.

## Critérios de sucesso
- [ ] Um tanque sai de um buraco profundo usando um item
- [ ] Bots usam o item

## Referências
- `docs/grappling-hook.md`
````

## Notas

Comentários curtos no cartão, criados com `kanban.py note`.

| `--tipo` | Quando | Exemplo |
|---|---|---|
| `progresso` | parte concluída | `Componente criado; falta o teste do reembolso.` |
| `decisao` | escolha que muda o cartão | `Alcance reduzido para 700 px: o mapa é estreito.` |
| `verificacao` | antes de "Em revisão" | `test_grapple.gd 8/8, lint sem críticos.` |
| `bloqueio` | não dá para seguir | `Falta a arte da corda.` |
| `desbloqueio` | impedimento resolvido | `Arte adicionada em 1a2b3c4.` |

## Prioridade

| Valor | Significado |
|---|---|
| P0 | O jogo não abre ou o loop fogueira → chefe não termina |
| P1 | Defeito visível em partida normal, ou trabalho do ciclo atual |
| P2 | Padrão |
| P3 | Ideia ou acabamento |
