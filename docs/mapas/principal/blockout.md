# Blockout do mapa principal

Cena: `game/level/area_principal.tscn`. Script: `game/level/area_principal.gd`.
Fonte das medidas: `mapa-principal.html` (lista `ZONAS`).

## Brief

| Item | Valor |
|---|---|
| Valor | O desenvolvedor sente a escala e o ritmo do caminho inteiro antes da arte e do M3. |
| Fatia | Geometria dos 5 trechos, abismo que mata, B1 e B2 reais. |
| Fora da fatia | Escudo (E), chefe (C), névoa funcional, fogueira funcional, arte, som, menus, gerador `@tool`. |
| Sinal de sucesso | Andar da fogueira até a arena, lutar com B1 e B2, e voltar ao spawn depois de cair no abismo. |

## Decisões

| Decisão | Razão |
|---|---|
| Uma CSG por zona. O nome do nó é o `id` da zona. | O teste confere cada zona com o doc. |
| Escada é rampa na colisão. | `CharacterBody3D` não sobe degraus. |
| E, névoa e C são `Marker3D`. | As entidades vêm no M2 e no M3. |
| Chão sólido de `alt` até Y = -1. | Os trechos parecem plataformas sobre o abismo. |
| `KillZone` em Y = -6. Cobre 104 × 80 m. | Quem cai morre. A tela de morte leva ao spawn. |
| `arena_m1` continua no projeto. | Os testes de duelo usam essa cena. |

## Conversão

Célula (x, y) vira mundo: `X = x * 2`, `Z = y * 2`, `Y = altura`. Uma célula tem 2 m.

## Zonas

Todos os nós ficam em `Zones/`.

| Zona | Nó | Tipo | Centro (X, Y, Z) m | Tamanho / altura |
|---|---|---|---|---|
| patio | `patio` | `CSGBox3D` | 14, -0,5, 32 | 24 × 1 × 12, topo 0 |
| rampa1 | `rampa1` | `CSGPolygon3D` | sobe leste de X 26 a 34, Z 30 a 38 | 0 → 3 m, ≈ 20,6° |
| baixo | `baixo` | `CSGBox3D` | 48, 1, 34 | 28 × 4 × 8, topo 3 |
| rampa2 | `rampa2` | `CSGPolygon3D` | sobe norte de Z 30 a 26, X 52 a 60 | 3 → 6 m, ≈ 36,9° |
| terraco | `terraco` | `CSGBox3D` | 54, 2,5, 23 | 12 × 7 × 6, topo 6 |
| ponte | `ponte` | `CSGBox3D` | 42, 2,5, 24 | 12 × 7 × 4, topo 6 |
| escada1 | `escada1` | `CSGPolygon3D` | sobe norte de Z 22 a 18, X 36 a 40 | 6 → 9 m, ≈ 36,9° |
| alto | `alto` | `CSGBox3D` | 37, 4, 11 | 14 × 10 × 14, topo 9 |
| escada2 | `escada2` | `CSGPolygon3D` | sobe oeste de X 30 a 26, Z 10 a 14 | 9 → 12 m, ≈ 36,9° |
| portao | `portao` | `CSGBox3D` | 24, 5,5, 12 | 4 × 13 × 4, topo 12 |
| arena | `arena` | `CSGCylinder3D` | 12, 5,5, 12 | raio 9,4 m, topo 12 |

## Marcadores e entidades

| Item | Nó | Posição (X, Y, Z) m |
|---|---|---|
| Fogueira F (spawn) | `%PlayerSpawn`, `%Player` | 11, 0,1, 32 |
| Básico 1 | `%EnemyB1` | 46, 3,1, 33 |
| Básico 2 | `%EnemyB2` | 35, 9,1, 14,4 |
| Escudo E | `%MarkerEscudo` | 44, 6, 22,8 |
| Névoa | `%MarkerNevoa` | 24, 12, 12 |
| Chefe C | `%MarkerChefe` | 12, 12, 12 |
| Abismo | `%KillZone` | 32, -6, 20 (104 × 2 × 80) |

## Pontos para o playtest

- O ângulo de 37° das rampas 2 e das escadas pode ficar lento. Ajuste o polígono.
- B2 está perto da borda da escada1. Ele pode cair.
- Existe um vão de 0,6 m entre a arena (raio 9,4 m) e o portão. O doc tem essa medida.
