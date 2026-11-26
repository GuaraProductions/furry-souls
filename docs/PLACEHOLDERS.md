# Placeholders

Lista de tudo que é provisório no projeto. Use esta lista quando trocar a arte, o som ou a interface.
Atualize a lista quando entrar um placeholder novo ou quando um sair.

## Antes de trocar

- **As cenas dos modelos são geradas.** `tools/build_animations.gd` escreve `game/entity/models/player_model.tscn`, `enemy_basic_model.tscn` e os `.res` de `game/entity/models/animations/`. Uma edição à mão nesses arquivos some na próxima vez que a ferramenta rodar. Mude a tabela `const` no topo da ferramenta e rode de novo:
  `& $env:GODOT4_BIN --headless --path . -s res://tools/build_animations.gd`
- **O código não depende da arte.** As entidades usam só a API do `CharacterModel` (`play`, `get_events`, `get_weapon_socket`, `get_shield_socket`) e os nomes de `AnimNames`. Um modelo novo precisa só ter esses nós (`%AnimationPlayer`, `%AnimationEvents`, `%WeaponSocket`, `%ShieldSocket` no jogador) e as animações com esses nomes e as faixas de método.
- **Os testes conferem o contrato.** `test/test_character_model.gd` falha se faltar uma animação, um evento (`hitbox_on`/`off`, `iframes_on`/`off`, `heal_point`, `action_end`) ou um soquete. Rode depois de cada troca.

## Resumo

| # | Área | Placeholder | Troca prevista | Marco |
|---|---|---|---|---|
| 1 | Personagem | Modelos da Quaternius (humanos) | Arte furry própria | Depois do MVP |
| 2 | Personagem | Inimigo = mesmo tipo de modelo, cor vermelha chapada | Modelo próprio do inimigo | Depois do MVP |
| 3 | Animação | Golpes montados de clipes que não foram feitos para isso | Animações próprias | Depois do MVP |
| 4 | Arma | Espada = caixa | Malha de espada | M3 ou depois |
| 5 | Arma | Escudo = cilindro achatado | Malha de escudo | M3 ou depois |
| 6 | Combate | Hitbox = caixa fixa na espada | Forma do tamanho da arma nova | Junto com 4 |
| 7 | Combate | Corpo e hurtbox = cápsulas | Ajuste ao modelo novo | Junto com 1 |
| 8 | Cenário | Arena de CSG cinza | Área do M3 (`docs/mapas/principal/`) | M3 |
| 9 | Cenário | Céu procedural e luz padrão | Iluminação da área | M3 |
| 10 | Interface | Barras = `TextureProgressBar` com textura provisória; frasco = `ColorRect` | Arte da HUD | M3 ou depois |
| 11 | Interface | Fonte do "VOCÊ MORREU" = fonte do sistema | Fonte com serifa no projeto | M3 |
| 12 | Interface | Cores tiradas do wireframe | Paleta final da HUD | M3 ou depois |
| 13 | Som | Nenhum som | SFX e música do chefe | M3 |
| 14 | Asset parado | `assets/Jacob/` (CC BY 4.0) | Usar com crédito ou apagar | Depois do MVP |
| 15 | Código | `game/Main.tscn` + `game/main.gd` (modelo vazio, sem uso) | Apagar | Qualquer hora |
| 16 | Entrada | Esc fecha o jogo (`quit_debug`) | Esc abre a pausa | M3 |
| 17 | Personagem | Chefe = `Superhero_Male` em escala 1,6, cor escura chapada (`boss_model.tscn`, gerado pela ferramenta) | Modelo próprio do chefe | Depois do MVP |
| 18 | Animação | Golpes do chefe montados de clipes UAL com preparo esticado (tabela `boss` em `tools/build_animations.gd`) | Animações próprias | Depois do MVP |
| 19 | Cenário | Névoa = plano branco translúcido + `Label3D` "[E] Atravessar" (`fog_gate.tscn`) | Shader de névoa e aviso na HUD | M3 ou depois |
| 20 | Interface | Barra do chefe e "INIMIGO DERROTADO" com as texturas e a fonte provisórias da HUD | Arte da HUD | M3 ou depois |
| 17 | Cenário | Blockout do mapa principal: CSG cinza e marcadores `MarkerEscudo`, `MarkerNevoa`, `MarkerChefe` | Modelos e arte da área do M3 | M3 |

## Detalhes

### 1–3. Personagens e animações

| Item | Arquivos | Hoje |
|---|---|---|
| Jogador | `assets/quaternius/ubc/base/Superhero_Male_FullBody.gltf` | Modelo humano CC0, sem cabelo |
| Inimigo básico | `assets/quaternius/ubc/base/Superhero_Female_FullBody.gltf` | Material trocado por vermelho chapado (`tint` na tabela da ferramenta), sem textura |
| Animações | `assets/quaternius/ual/UAL1_Standard.glb`, `assets/quaternius/ual2/UAL2_Standard.glb` | 15 animações montadas pela ferramenta |

Todos os modelos e animações usam o esqueleto de 65 ossos da Quaternius (`root`, `pelvis`, `hand_r`…). Um modelo novo com outro esqueleto precisa de retarget (`BoneMap`) ou de animações próprias.

Animações que são adaptação, não o clipe certo para o papel:

| `AnimNames` | Fonte | Adaptação | Risco |
|---|---|---|---|
| `ATTACK_LIGHT_1` / `_2` | `Sword_Regular_A`/`B` + recuperação | Dois clipes juntos e acelerados | O golpe sai em 0,07 s: quase sem preparo |
| `ATTACK_HEAVY` | `Sword_Regular_C` | Acelerado para 1,2 s | É um golpe de combo, não um pesado |
| `BLOCK` | `Idle_Shield` | Usado como pose de bloqueio | Não é um bloqueio de verdade |
| `BLOCK_HIT` | `Sword_Block` | Encurtado para 0,5 s | |
| `ENEMY_ATTACK_A` | `Sword_Regular_A` + recuperação | Preparo esticado para 0,5 s | Pode parecer lento |
| `ENEMY_ATTACK_B` | `Sword_Heavy_Combo` cortado em 0,8 s | Só o primeiro golpe; preparo esticado para 1,0 s (≈ 2,6× mais lento) | Pode parecer lento |
| `IDLE` | `Sword_Idle` | Loop forçado (a fonte não tem loop) | Pode dar um salto na volta do loop |

As janelas do golpe (`hitbox_on`/`off`) saem da velocidade do osso `hand_r`, com no mínimo 0,12 s. Com animações próprias, ponha os keyframes à mão e tire essa regra da ferramenta.

### 4–7. Arma, escudo e colisão

| Item | Arquivo | Hoje |
|---|---|---|
| Espada | `player_model.tscn`, `enemy_basic_model.tscn` (nó `Sword` em `%WeaponSocket`) | `BoxMesh` ≈ 0,06 × 0,06 × 0,9 m, ao longo de +Z da mão |
| Escudo | `player_model.tscn` (nó `Shield` em `%ShieldSocket`) | `CylinderMesh` achatado, virado para −X da mão esquerda |
| Hitbox | `player.tscn`, `enemy_basic.tscn` (`%Hitbox`, `BoxShape3D`) | 0,15 × 0,15 × 1,0 m; o código a move para o `%WeaponSocket` |
| Corpo / hurtbox | `player.tscn`, `enemy_basic.tscn` | `CapsuleShape3D` de ≈ 1,8 m |

A direção da espada e do escudo saiu dos dados dos ossos e ninguém conferiu na tela. Confira primeiro.

### 8–9. Cenário

`game/level/arena_m1.tscn`: chão de 30 × 30 m, 4 paredes e 2 pilares em `CSGBox3D` com `StandardMaterial3D` cinza. Céu `ProceduralSkyMaterial` e uma `DirectionalLight3D`. Os nós `%PlayerSpawn` (`RespawnPoint`), `%EnemySpawn1` e `%EnemySpawn2` e o script `arena_m1.gd` não são placeholder: leve-os para a área nova.

### 17. Blockout do mapa principal

`game/level/area_principal.tscn` (cena principal). Medidas e posições: `docs/mapas/principal/blockout.md`.

| Item | Nós | Hoje |
|---|---|---|
| Chão e arena | `Zones/patio`, `baixo`, `terraco`, `ponte`, `alto`, `portao` (`CSGBox3D`), `Zones/arena` (`CSGCylinder3D`) | Blocos cinza sólidos até Y = -1, `StandardMaterial3D` chapado |
| Rampas e escadas | `Zones/rampa1`, `rampa2`, `escada1`, `escada2` (`CSGPolygon3D`) | Cunhas. A escada é uma rampa lisa, sem degraus |
| Escudo, névoa, chefe | `%MarkerEscudo`, `%MarkerNevoa`, `%MarkerChefe` (`Marker3D`) | Só marcam o lugar. Não há entidade |
| Abismo | `%KillZone` (`game/system/checkpoint/kill_zone.tscn`) | Não é placeholder: a lógica fica |

Troque as CSG por malhas ou `StaticBody3D` com a arte do M3. Mantenha os nomes dos nós e a camada `WORLD`: `test/test_area_principal.gd` usa os dois.

### 10–12. Interface

| Item | Arquivo | Hoje |
|---|---|---|
| Vida, dano recente, estamina | `game/ui/hud.tscn`, `assets/ui/bar_*_placeholder.png` | `TextureProgressBar` (nine-patch); `tint_progress` com as cores de `docs/telas/telas-mvp.html` (`#d0435a`, `#d9a441`, `#4fa36b`) |
| Frasco | `game/ui/hud.tscn` (`FlaskIcon`) | `ColorRect` laranja + `Label` com as cargas |
| Vida do inimigo (sobre a cabeça) | `game/entity/components/world_health_bar.tscn`, `.gdshader` | `QuadMesh` com shader billboard; preenchimento `#d0435a` sobre fundo escuro |
| Marca do lock-on | `game/ui/hud.tscn` (`%LockMarker`) | Ponto simples |
| "VOCÊ MORREU" | `game/ui/death_screen.tscn` | `SystemFont` ("Cormorant Garamond", "Georgia", "Times New Roman"): depende das fontes do PC |

A lógica (`Hud`, `DeathSequence`) não muda com a arte nova; troque só os nós visuais e mantenha os `%` usados pelo script.

### 14–16. Outros

- `assets/Jacob/`: modelo furry CC BY 4.0 (jupifox). Só tem `Idle` e `ReadySword`. Não é usado. Se entrar no jogo, precisa de crédito na tela de créditos e de animações.
- `game/Main.tscn` e `game/main.gd`: o modelo vazio do projeto. A cena principal é `game/level/arena_m1.tscn`.
- `quit_debug` (Esc) em `game/data/player_controls.gd` e `game/level/arena_m1.gd`: só para testar o M1. No M3, Esc abre a pausa.

## Licenças

| Pasta | Licença | Crédito |
|---|---|---|
| `assets/quaternius/` | CC0 1.0 | Não exige (Quaternius) |
| `assets/Jacob/` | CC BY 4.0 | Exige (jupifox) |
