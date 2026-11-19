# furry-souls: escopo do MVP

Este documento define o que entra no MVP. Não construa nada fora dele sem aprovação.

## 1. Valor

> Para o jogador de souls-like, que quer **dominar um combate punitivo e justo**, o MVP dá
> **um ciclo completo de aprender o padrão, morrer e vencer**.

## 2. Espaço jogável

```
[Fogueira] -> básico -> escudo -> básico -> [Névoa] -> CHEFE (2 fases)
	 ^                                                     |
	 +------------------- morte: volta aqui ---------------+
```

Uma área curta com 3 a 5 inimigos comuns. Teclado e mouse.

Esquemática e elevação: `docs/mapas/principal/mapa-principal.html`.

## 3. O que entra no MVP

| Grupo | Item | Regra |
|---|---|---|
| Movimento | Andar, correr, câmera em 3ª pessoa | Correr gasta estamina |
| Combate | Ataque leve, ataque pesado | Pesado: mais dano, mais estamina, mais lento |
| Combate | Esquiva (rolamento) | Quadros de invencibilidade |
| Combate | Bloqueio com escudo | O golpe bloqueado gasta estamina |
| Combate | Lock-on | Trava no alvo mais próximo do centro da tela; troca de alvo |
| Recurso | Estamina | Volta depois de um atraso; ação com estamina 0 não sai |
| Recurso | Frasco de cura | Cargas limitadas; animação longa; cargas voltam na fogueira |
| Morte | Respawn simples | Volta à fogueira; vida, frascos e inimigos voltam. Sem moeda |
| Mundo | Fogueira, névoa do chefe | Descansar na fogueira também reinicia a área |
| Inimigos | Básico, duas variações de ataques | Ataques com aviso claro |
| Inimigos | Com escudo, duas variações de ataque | Bloqueia ataque leve; o ataque pesado quebra a guarda |
| Chefe | 2 fases, três variações de ataques nas fases | A 2ª fase começa em 50 % da vida e muda os golpes |
| HUD | Vida, estamina, frascos, barra do chefe, "você morreu" | |
| Telas | Menu principal, pausa | Pausa: Continuar, Reiniciar, Sair |
| Som | SFX básicos e música do chefe | Golpe, esquiva, bloqueio, morte | (freesounds, elevenlabs mcp)
| Arte | Modelos e animações prontos (CC0, ex.: Quaternius) | O visual furry vem depois do MVP |

Esquemática das telas (menu principal, HUD, pausa, "você morreu"): `docs/telas/telas-mvp.html`.

## 4. Marcos

Cada marco é jogável sozinho.

| Marco | Entrega | Pergunta que responde |
|---|---|---|
| M1 Duelo | Jogador com todas as ações + inimigo básico + respawn, arena simples | O combate já é bom? |
| M2 Chefe | Chefe de 2 fases + névoa + barra do chefe | Existe um desafio para dominar? |
| M3 Área | Caminho, inimigo com escudo, fogueira, menus, som | O loop completo funciona? |

## 5. Fora do MVP

- Parry e golpe crítico
- Ataque pelas costas
- Almas e subir nível
- Inventário e troca de equipamento
- Magia
- Pulo
- NPCs e diálogo
- Save em disco
- Controle (gamepad)
- Mais áreas e atalhos
- Arte furry própria
- Multiplayer
- Console de dev (o usuário define depois)

## 6. Sinal de sucesso

> Eu jogo o MVP do início ao fim, e o combate parece Dark Souls 3, com leitura clara dos golpes.

## 7. Decisões

| Decisão | Alternativa | Razão |
|---|---|---|
| Foco: domínio do combate | Chefe, exploração, build | É o loop central de DS3 |
| Área curta + chefe | Só arena; duas áreas com atalho | Testa o loop morte → volta com esforço médio |
| Respawn sem almas | Almas + mancha; subir nível | Almas sem uso não dão valor; menos UI |
| 2 comuns + chefe de 2 fases | Menos inimigos ou chefe de 1 fase | O inimigo com escudo dá uso ao ataque pesado |
| Arte pronta | Blockout; arte própria | Golpes legíveis cedo sem custo de modelagem |
| Sem gamepad | Teclado + controle | Escolha do usuário |
| Sem parry | Parry + crítico | Alto custo de animação e de ajuste |
| Dados por `Resource` injetado | Sinais entre nós; autoload `EventBus` | Escolha do usuário; segue a regra de injeção de dependência do `CLAUDE.md` |

## 8. Técnico

Suposições. Corrija só as exceções.

| Área | Padrão proposto | Risco |
|---|---|---|
| Personagem | `CharacterBody3D`, movimento em `_physics_process` | Baixo |
| Câmera | `SpringArm3D`; lock-on move a câmera para o alvo | Câmera presa em paredes |
| Estados | Máquina de estados em nós-componente (jogador e IA) | Estados demais no chefe |
| Golpes | Hitbox/hurtbox `Area3D` ligadas por faixas da animação | Janela errada = golpe injusto |
| Dados | Injeção de dependência por `Resource`: cada componente recebe o dado por `@export` (ex.: `@export var stats: CharacterStats`), ligado no editor. **O `Resource` precisa existir em disco como `.tres`.** A Godot carrega um `.tres` uma vez e entrega a mesma instância a todos que apontam para ele; só assim os componentes compartilham o estado. Um `Resource` embutido na cena (sub-resource) ou criado por `new()`/`duplicate()` é uma instância separada e não compartilha nada. Os componentes escutam o sinal `changed` do `Resource`. Classes em `game/data`: `CharacterStats`, `WeaponData`, `AttackData` | Dois personagens que apontam para o mesmo `.tres` dividem o estado (a vida, por exemplo): cada personagem tem o próprio `.tres` |
| Respawn | Um `Resource` em disco (ex.: `area_state.tres`) é injetado por `@export` na fogueira, no jogador e nos inimigos. A fogueira pede o reinício por um sinal desse `Resource`; cada um volta ao estado inicial. Sem autoload | Inimigos que não voltam ao estado inicial |
| Entrada | Ações do InputMap no `PlayerControls` (`player_controls.tres`, uma `StringName` por ação), injetado por `@export`; teclado e mouse | Baixo |
| Animação | Personagem e Universal Animation Library da Quaternius (CC0), sem retarget. Cada animação salva como `.res` com "Keep Custom Tracks" | Falta de uma animação (beber, bloqueio) |
| Testes | GUT: estamina, dano, bloqueio, fases do chefe, escolha do alvo do lock-on, máquinas de estado | Baixo |
| Desempenho | 60 fps no PC de desenvolvimento | Baixo na área curta |
