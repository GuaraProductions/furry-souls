# M1: contratos entre os pacotes

Cada pacote entrega exatamente a API abaixo. Não mude um arquivo que já existe na fase 0.
Se o contrato não basta, pare e relate. Código e comentários em inglês.

## 1. O que já existe (fase 0, não mudar)

| Arquivo | API |
|---|---|
| `game/data/character_stats.gd` | `CharacterStats`. Exportados: `max_health`, `max_stamina`, `stamina_regen_rate`, `stamina_regen_delay`, `sprint_cost_per_second`, `roll_cost`, `flask_max`, `flask_heal`, `jog_speed`, `sprint_speed`, `heal_walk_speed`, `roll_distance`. Estado (sem export, com clamp e `emit_changed()` no setter): `health`, `stamina`, `flask_charges`. Métodos: `reset_health()` (vida + frascos), `reset_stamina()`, `is_dead()` |
| `game/data/attack_data.gd` | `AttackData`: `animation` (valor de `AnimNames`), `damage`, `stagger_time`, `stamina_cost`, `move_distance`, `reach` (para a IA) |
| `game/data/weapon_data.gd` | `WeaponData`: `light_attacks: Array[AttackData]` (cadeia em ordem), `heavy_attack` |
| `game/data/area_state.gd` + `area_state.tres` (`uid://cgauewpdnhvls`) | `AreaState`: `signal reset_requested`, `request_reset()` |
| `game/data/player_controls.gd` + `player_controls.tres` (`uid://c2e1upsf2bvyo`) | `PlayerControls`: uma `StringName` por ação; `all_actions()`, `missing_actions()` |
| `game/system/state/state.gd` | `State` (o nome do nó é o id): `enter(msg)`, `exit()`, `physics_update(delta)`, `handle_input(event)`, `request(to, msg)`, `signal transition_requested(to, msg)` |
| `game/system/state/state_machine.gd` | `StateMachine`: `@export initial_state`, `transition_to(to, msg)`, `physics_update(delta)`, `handle_input(event)`, `current_name()`, `has_state()`, `signal state_changed(from, to)`. Não processa sozinha: o dono chama |
| `game/system/animation/animation_events.gd` | `AnimationEvents`: métodos das faixas `hitbox_on/off`, `iframes_on/off`, `heal_point`, `action_end` → sinais `hitbox_enabled/disabled`, `iframes_started/ended`, `heal_reached`, `action_ended`. Constantes `METHOD_*` |
| `game/system/animation/anim_names.gd` | `AnimNames`: `IDLE`, `JOG`, `HIT`, `DEATH`, `SPRINT`, `ROLL`, `ATTACK_LIGHT_1/2`, `ATTACK_HEAVY`, `BLOCK`, `BLOCK_HIT`, `GUARD_BREAK`, `DRINK`, `ENEMY_ATTACK_A/B`; listas `PLAYER_ANIMATIONS`, `ENEMY_BASIC_ANIMATIONS` |
| `game/system/groups.gd` | `Groups.LOCKABLE`, `PLAYER`, `ENEMY` |
| `game/system/physics_layers.gd` | `PhysicsLayers.WORLD`, `PLAYER_BODY`, `ENEMY_BODY`, `PLAYER_HURTBOX`, `ENEMY_HURTBOX` (tabela de quem escaneia quem no arquivo) |
| `project.godot` | InputMap com as ações de `PlayerControls`; nomes das camadas 1–5 |

Regra de entrada: `attack_heavy` é Shift + botão esquerdo. Teste `attack_heavy` antes de `attack_light` e use `exact_match = true` nos dois (`event.is_action_pressed(action, false, true)`).

## 2. O que cada pacote entrega

### A Stats: `game/system/stats/`

`StaminaComponent extends Node`
- `@export var stats: CharacterStats`, `@export var area_state: AreaState`
- `signal exhausted` (a estamina chegou a 0)
- `var regen_multiplier: float = 1.0` (o bloqueio põe 0,5)
- `can_act() -> bool`: `true` se `stamina > 0` (regra do DS3)
- `spend(amount: float)`: tira, sem ficar abaixo de 0, e reinicia o atraso da volta
- `drain(rate: float, delta: float)`: gasto contínuo (correr); também reinicia o atraso
- `tick(delta: float)`: volta da estamina depois de `stamina_regen_delay`. O dono chama a cada frame de física
- `_ready()`: `stats.reset_stamina()`. Em `reset_requested`: `stats.reset_stamina()`

`HealthComponent extends Node`
- `@export var stats: CharacterStats`, `@export var area_state: AreaState`
- `signal damaged(amount: float)`, `signal healed(amount: float)`, `signal died`, `signal restored`
- `take_damage(amount: float)`: ignora se já morto; `died` uma vez só
- `heal(amount: float)`
- `use_flask() -> bool`: gasta uma carga se houver; não cura (a cura vem no `heal_reached`, com `heal(stats.flask_heal)`)
- `_ready()`: `stats.reset_health()`. Em `reset_requested`: `stats.reset_health()` e `restored`

### B Combate: `game/system/combat/`

`Hurtbox extends Area3D`
- `@export var owner_body: Node3D`
- `var invulnerable: bool`, `var blocking: bool`, `@export_range var block_half_angle_deg: float = 60.0`
- `signal hit_received(attack: AttackData, attacker: Node3D)`, `signal hit_blocked(attack: AttackData, attacker: Node3D)`
- `receive_hit(attack, attacker)`: invencível → nada; `blocking` e atacante na frente → `hit_blocked`; senão `hit_received`
- `is_in_front(point: Vector3) -> bool`: a frente é o `-Z` global do Hurtbox

`Hitbox extends Area3D` (camada 0; a máscara vem da cena dona)
- `@export var attacker: Node3D`
- `signal hit_landed(hurtbox: Hurtbox)`
- `activate(attack: AttackData)`, `deactivate()`, `is_active() -> bool`
- Um acerto por Hurtbox por ativação. Ignora o Hurtbox do próprio `attacker`. Confere também as áreas que já estão sobrepostas no `activate`

Hit stop: **não construir** (sem aprovação).

### C Câmera e lock-on: `game/system/camera/`

`third_person_camera.tscn`, raiz `ThirdPersonCamera extends Node3D` (`top_level`), filhos `SpringArm3D` → `Camera3D`
- `@export var follow: Node3D`, sensibilidade, limites de inclinação e comprimento do braço em `@export_range`
- Mouse livre em `_unhandled_input` (`InputEventMouseMotion`)
- `set_lock_target(target: Node3D)`: `null` = câmera livre; com alvo, gira suave para o alvo
- `get_camera() -> Camera3D`, `flat_forward() -> Vector3`, `flat_right() -> Vector3` (para mover relativo à câmera)

`LockOnComponent extends Node` (sem entrada própria; o jogador chama)
- `@export_range var max_range: float = 15.0`, `@export_range var break_range: float = 20.0`
- `signal target_changed(target: Node3D)` (`null` ao soltar)
- `var target: Node3D`
- `toggle(cam_pos: Vector3, cam_forward: Vector3)`: trava no melhor alvo ou solta
- `cycle(direction: int, cam_pos: Vector3, cam_forward: Vector3)`: +1 direita, −1 esquerda; sem volta circular
- `update(owner_pos: Vector3)`: solta se o alvo saiu do grupo, foi liberado ou passou de `break_range`
- `static choose_target(cam_pos, cam_forward, candidates: Array[Node3D], max_range) -> Node3D`: menor ângulo até o centro, dentro do alcance
- `static next_target(current, cam_pos, cam_forward, candidates, max_range, direction) -> Node3D`
- Candidatos: os nós do grupo `Groups.LOCKABLE` (`Marker3D` na altura do peito)

### D UI: `game/ui/`

`hud.tscn`, raiz `Hud extends Control`
- `@export var player_stats: CharacterStats`; escuta `changed`
- Vida (vermelho, trecho amarelo de dano recente que encolhe depois de 0,6 s), estamina (verde, mais fina), frasco com o número de cargas (apagado com 0). Largura proporcional ao máximo
- `set_lock_target(target: Node3D)`: ponto sobre o alvo (`get_viewport().get_camera_3d().unproject_position`); `null` esconde

`death_screen.tscn`, raiz `DeathScreen extends CanvasLayer`, lógica em `DeathSequence` (testável sem tela)
- Fases e tempos (`@export_range`): morte 2 s → preto e branco 1 s → texto aparece 1 s → texto parado 3 s → fade para preto 1 s → respawn 1 s
- `start()`, `signal reset_point_reached` (início do respawn, 8 s), `signal sequence_finished` (9 s)
- Texto "VOCÊ MORREU", vermelho, fonte com serifa, faixa escura no centro. Nenhuma tecla pula
- Cores de `docs/telas/telas-mvp.html`

### E Arena e respawn: `game/level/`, `game/system/checkpoint/`

`arena_m1.tscn` (raiz `Node3D`): `WorldEnvironment`, `DirectionalLight3D` com sombra, chão CSG 30 × 30 m, 4 paredes de 3 m, tudo na camada `WORLD` com colisão. Nós `%PlayerSpawn` (`RespawnPoint`), `%EnemySpawn1`, `%EnemySpawn2` (`Marker3D`), a 10 m um do outro.

`RespawnPoint extends Marker3D`
- `@export var area_state: AreaState`, `@export var target: Node3D`
- `place_target()`: põe o `target` na transformação do marcador; zera `velocity` se for `CharacterBody3D`
- Em `reset_requested`: `place_target()`

### F Animações: `assets/quaternius/`, `game/entity/models/`

`player_model.tscn` e `enemy_basic_model.tscn`, raiz `CharacterModel extends Node3D`
- Filhos: o modelo importado, `%AnimationPlayer`, `%AnimationEvents`, `%WeaponSocket` (`BoneAttachment3D` na mão direita, com uma espada simples). O jogador tem também `%ShieldSocket` (mão esquerda, escudo simples)
- Biblioteca padrão (`""`) com os nomes de `AnimNames` (lista `PLAYER_ANIMATIONS` ou `ENEMY_BASIC_ANIMATIONS`). Cada animação salva como `.res` com "Keep Custom Tracks"
- Faixas de método para `%AnimationEvents`: `hitbox_on`/`hitbox_off` nos golpes (na parte do golpe que corta), `iframes_on`/`iframes_off` no rolamento (≈ 0,10 a 0,45 s), `heal_point` no gole, `action_end` no fim de cada ação de uma vez só
- `play(anim: StringName, blend: float = 0.1)`, `animation_length(anim) -> float`, `current_position() -> float`, `get_events() -> AnimationEvents`, `get_weapon_socket() -> BoneAttachment3D`, `get_shield_socket() -> BoneAttachment3D` (null no inimigo), `signal animation_finished(anim: StringName)`
- Cenas: `player_model.tscn` = `uid://4ch6dg6dsnrr`, `enemy_basic_model.tscn` = `uid://dha5ge7u53e5h`. A `AnimationPlayer` chama as faixas de método de forma adiada: os sinais do `AnimationEvents` chegam um frame depois
- Se faltar uma animação na fonte, use a mais parecida e relate

Fontes (CC0, mesmo esqueleto de 65 ossos, sem retarget): `assets/quaternius/ual/UAL1_Standard.glb`, `assets/quaternius/ual2/UAL2_Standard.glb`. Modelos: jogador `assets/quaternius/ubc/base/Superhero_Male_FullBody.gltf`, inimigo `Superhero_Female_FullBody.gltf`. A espada e o escudo são malhas simples.

| `AnimNames` | Fonte | Duração alvo | Faixas de método |
|---|---|---|---|
| `IDLE` | UAL1 `Sword_Idle` | original, loop | — |
| `JOG` | UAL1 `Jog_Fwd` | original, loop | — |
| `SPRINT` | UAL1 `Sprint` | original, loop | — |
| `ROLL` | UAL1 `Roll` | 0,8 s | `iframes_on` 0,10 s, `iframes_off` 0,45 s, `action_end` |
| `ATTACK_LIGHT_1` | UAL2 `Sword_Regular_A` + `Sword_Regular_A_Rec` | 0,8 s | `hitbox_on/off` na parte que corta, `action_end` |
| `ATTACK_LIGHT_2` | UAL2 `Sword_Regular_B` + `Sword_Regular_B_Rec` | 0,85 s | idem |
| `ATTACK_HEAVY` | UAL2 `Sword_Regular_C` | 1,2 s | idem |
| `BLOCK` | UAL2 `Idle_Shield` | original, loop | — |
| `BLOCK_HIT` | UAL2 `Sword_Block` | 0,5 s | `action_end` |
| `GUARD_BREAK` | UAL2 `Idle_Shield_Break` | 1,0 s | `action_end` |
| `DRINK` | UAL2 `Consume` | 1,4 s | `heal_point` 0,8 s, `action_end` |
| `HIT` | UAL1 `Hit_Chest` | 0,4 s | `action_end` |
| `DEATH` | UAL1 `Death01` | original | — |
| `ENEMY_ATTACK_A` | UAL2 `Sword_Regular_A` + `Sword_Regular_A_Rec` | preparo 0,5 s antes do `hitbox_on`, total ≈ 1,2 s | `hitbox_on/off`, `action_end` |
| `ENEMY_ATTACK_B` | UAL2 primeiro golpe de `Sword_Heavy_Combo` | preparo 1,0 s antes do `hitbox_on`, total ≈ 1,8 s | `hitbox_on/off`, `action_end` |

Operações permitidas no `.res` (por script, não à mão): juntar dois clipes, cortar um trecho, mudar a escala de tempo de um trecho (o preparo pode ser mais lento que o resto) e mudar o caminho das faixas para o esqueleto do modelo. Achar a parte que corta: a velocidade do osso `hand_r` passa de um limite.

## 3. Fase 2 (usa tudo acima)

| | Jogador (`game/entity/player/`) | Inimigo básico (`game/entity/enemy_basic/`) |
|---|---|---|
| Raiz | `Player extends CharacterBody3D`, grupo `PLAYER`, camada `PLAYER_BODY`, máscara `WORLD \| ENEMY_BODY` | `EnemyBasic extends CharacterBody3D`, grupo `ENEMY`, camada `ENEMY_BODY`, máscara `WORLD \| PLAYER_BODY \| ENEMY_BODY` |
| Filhos | modelo F, `StaminaComponent`, `HealthComponent`, `Hurtbox` (camada `PLAYER_HURTBOX`), `Hitbox` (máscara `ENEMY_HURTBOX`) no `%WeaponSocket`, `LockOnComponent`, `ThirdPersonCamera`, `StateMachine` | modelo F, os mesmos componentes, `Hurtbox` (`ENEMY_HURTBOX`), `Hitbox` (máscara `PLAYER_HURTBOX`), `%LockOnPoint` no grupo `LOCKABLE`, `StateMachine` |
| Exporta | `stats`, `weapon`, `controls`, `area_state` | `stats`, `weapon` (golpes A e B), `area_state`, `target: Node3D` (o jogador) |
| Sinais | `died`, `lock_target_changed(target)` | `died` |
| Reinício | Vida, estamina, estado → parado | Vida, posição inicial, estado → parado, volta ao grupo `LOCKABLE` |
| `.tres` | `game/data/player/player_stats.tres`, `player_weapon.tres`, golpes | `game/data/enemy_basic/enemy_basic_01_stats.tres`, `_02_stats.tres`, `enemy_basic_weapon.tres`, golpes |
