# M2: contratos entre os pacotes

Cada pacote entrega exatamente a API abaixo. Não mude um arquivo fora da coluna "Dono de" do seu pacote.
Se o contrato não basta, pare e relate. Código e comentários em inglês. Siga o `CLAUDE.md`.

Brief do M2 (valor, golpes, decisões): seção 5 deste arquivo.

## 1. O que já existe (não mudar)

Tudo de `docs/m1/CONTRATOS.md` seção 1 e 2, mais a fase 0 do M2 (commit `cae73a9`):

| Arquivo | API |
|---|---|
| `game/data/attack_data.gd` | `AttackData` ganha `posture_damage` (−1 = usar `damage`), `min_reach` (0 = sem mínimo), `posture_amount() -> float`, `in_range(distance) -> bool` (`min_reach <= d <= reach`) |
| `game/data/boss_moveset.gd` | `BossMoveset`: `phase_threshold` (0,5), `max_posture` (120), `posture_decay_rate` (30/s), `posture_decay_delay` (2 s); `phase_for_ratio(health_ratio) -> int` (1 acima do limiar, 2 no limiar ou abaixo) |
| `game/data/boss_encounter.gd` + `game/data/boss/boss_encounter.tres` (`uid://b2bnc0unt3r4m`) | `BossEncounter`: `enum Status { INACTIVE, ACTIVE, DEFEATED }`, `status`, `boss_name`; `signal started`, `defeated`, `reset_done`; `start()` (só de INACTIVE), `defeat()` (só de ACTIVE), `reset()` (só de ACTIVE: DEFEATED fica); `is_active()`, `is_defeated()` |
| `game/system/animation/anim_names.gd` | `BOSS_OVERHEAD`, `BOSS_COMBO`, `BOSS_DASH` (fase 1); `BOSS_LEAP`, `BOSS_LONG_COMBO`, `BOSS_HOOK` (fase 2); `BOSS_PHASE_SHIFT`, `BOSS_POSTURE_BREAK`; lista `BOSS_ANIMATIONS` (também `IDLE`, `JOG`, `DEATH`) |
| `game/system/animation/animation_events.gd` | Novo: `aoe_on`/`aoe_off` → `signal aoe_enabled`/`aoe_disabled`; `METHOD_AOE_ON`/`OFF` |
| `game/data/player_controls.gd` | Nova ação `interact` (E) no InputMap e em `all_actions()` |
| `game/main.gd` + `game/Main.tscn` | `Main` instancia a fase (`@export map_to_load`) e chama `level.bind_ui(hud, death_screen)`. `Hud` e `DeathScreen` ficam em `Main.tscn` |

Arquivos compartilhados que **nenhum pacote muda**: `anim_names.gd`, `animation_events.gd`, `attack_data.gd`, `boss_moveset.gd`, `boss_encounter.gd`, `player_controls.*`, `project.godot`, `groups.gd`, `physics_layers.gd`, `character_stats.gd`.

## 2. Onda 1 (em paralelo)

### M Modelo do chefe

**Dono de:** `tools/build_animations.gd`, `game/entity/models/boss_model.tscn`, `game/entity/models/animations/boss_*.res`, `test/test_character_model.gd`.

- Nova entrada `boss` na tabela da ferramenta: modelo `Superhero_Male_FullBody.gltf`, escala 1,6, cor escura chapada (`tint`, ex. `#2a2633`), espada ≈ 1,6 m (mesma regra do `WeaponSocket`). Sem `ShieldSocket`.
- Cena `boss_model.tscn`, raiz `CharacterModel`, mesmos nós de `enemy_basic_model.tscn` (`%AnimationPlayer`, `%AnimationEvents`, `%WeaponSocket`).
- Animações (nomes de `AnimNames`, fontes UAL; ajuste o tempo para ter aviso claro):

| `AnimNames` | Fonte | Duração alvo | Faixas |
|---|---|---|---|
| `BOSS_OVERHEAD` | UAL2 `Sword_Heavy_Combo` até o 1º golpe | ≈ 1,8 s (preparo ≥ 0,8 s) | 1 janela de hitbox |
| `BOSS_COMBO` | UAL2 `Sword_Regular_Combo` | ≈ 2,2 s | 3 janelas de hitbox |
| `BOSS_DASH` | UAL2 `Sword_Dash` | ≈ 1,4 s | 1 janela |
| `BOSS_LEAP` | UAL2 `NinjaJump_Start` + `NinjaJump_Land` | 2,3 s (agachar 0,4 + impulso 0,1 + voo 0,8 + recuperar 1,0) | `takeoff` quando os pés saem do chão (0,5 s); `aoe_on`/`aoe_off` quando os pés tocam o chão (1,3 s, ≈ 0,15 s). A ferramenta acha os dois quadros pela altura dos pés. |
| `BOSS_LONG_COMBO` | UAL2 `Sword_Heavy_Combo` inteiro | ≈ 2,6 s | 1 janela por golpe |
| `BOSS_HOOK` | UAL2 `Melee_Hook` + `Melee_Hook_Rec` | ≈ 1,0 s (preparo ≈ 0,35 s) | 1 janela |
| `BOSS_PHASE_SHIFT` | UAL1 `Spell_Simple_Enter` (ou UAL2 `Idle_No_Loop`) | ≈ 1,5 s | — |
| `BOSS_POSTURE_BREAK` | UAL2 `Idle_Shield_Break` (ou `Hit_Knockback`) | ≈ 2,0 s | — |
| `IDLE`, `JOG`, `DEATH` | as mesmas do inimigo básico | | |

- Todas as ações de uma vez têm `action_end` no fim. Cada `hitbox_on` tem um `hitbox_off` depois, antes do próximo `hitbox_on`.
- Testes: `test_character_model.gd` carrega `boss_model.tscn` e confere `BOSS_ANIMATIONS`, os pares de hitbox, o par `aoe` em `BOSS_LEAP`, `action_end` e o soquete. **Não apague casos que existem.**
- Rode a ferramenta: `& $env:GODOT4_BIN --headless --path . -s res://tools/build_animations.gd`. Relate o UID de `boss_model.tscn`.

### P Postura

**Dono de:** `game/system/stats/posture_component.gd`, `test/test_posture_component.gd`.

`PostureComponent extends Node` (`set_process(false)`; o dono chama `tick`)
- `@export var moveset: BossMoveset`
- `signal broken` (uma vez por quebra)
- `var posture: float` (0 a `max_posture`)
- `add(amount: float)`: soma; reinicia o atraso da queda; em `>= max_posture` emite `broken` e volta a 0
- `tick(delta: float)`: depois de `posture_decay_delay` sem `add`, tira `posture_decay_rate * delta`, sem ficar abaixo de 0
- `reset()`: posture 0, atraso zerado
- `ratio() -> float`
- Testes: soma, quebra uma vez e volta a 0, sem queda antes do atraso, queda depois, não fica negativa, reset, `moveset` null → `push_warning` e nada quebra

### U HUD e vitória

**Dono de:** `game/ui/hud.gd`, `game/ui/hud.tscn`, `game/ui/victory_screen.gd`, `game/ui/victory_screen.tscn`, `test/test_hud.gd`, `test/test_victory_screen.gd`.

`Hud` (adicionar, sem mudar o que existe)
- `bind_boss(encounter: BossEncounter, stats: CharacterStats)`: liga a barra; `null` desliga. A fase chama (os dados do chefe vêm da fase, não do `Main`)
- Barra do chefe embaixo, no centro, largura fixa (≈ 60 % da tela), nome `encounter.boss_name` em cima à esquerda, vermelho com trecho amarelo de dano recente (mesma regra da barra do jogador)
- Aparece em `started`. Some em `defeated` e em `reset_done`. Começa escondida
- Escuta `stats.changed` só enquanto visível

`VictoryScreen extends CanvasLayer` (cena nova; **não** mude `death_screen.*` nem `death_sequence.gd`)
- `start()`: faixa escura + "INIMIGO DERROTADO" em dourado (`#d9a441`), mesma fonte e faixa do "VOCÊ MORREU"; texto aparece 1 s, fica 3 s, some 1 s. Sem tela preta, sem respawn
- `signal sequence_finished`; `is_playing() -> bool`
- Lógica de tempo testável sem tela (reuse `DeathSequence` com `set_duration` de DYING, GRAYSCALE, FADE_OUT e RESPAWN em 0, ou uma classe própria pequena)
- Testes: barra escondida no início; aparece em `started`; some em `defeated` e `reset_done`; segue a vida; `bind_boss(null, null)` não falha; vitória termina e emite `sequence_finished` uma vez

### N Névoa e `interact`

**Dono de:** `game/entity/fog_gate/*`, `game/entity/player/player.gd`, `game/entity/player/player_input.gd`, `game/entity/player/player_states.gd`, `game/entity/player/states/fog_traverse_state.gd`, `game/entity/player/player.tscn`, `test/test_fog_gate.gd`, `test/test_player.gd`.

`FogGate extends Node3D` (`fog_gate.tscn`)
- `@export var encounter: BossEncounter`, `@export var area_state: AreaState`
- Filhos: `%Fog` (malha plana translúcida, branca), `%PromptArea` (`Area3D`, máscara `PLAYER_BODY`, ≈ 2 m na frente), `%Wall` (`StaticBody3D`, camada `WORLD`, desligado no início), `%EntryPoint` e `%ExitPoint` (`Marker3D`, antes e depois da névoa)
- Quando o jogador entra em `%PromptArea`: `player.set_interactable(self)` e o aviso aparece; quando sai: `player.set_interactable(null)`
- `interact(player: Player)`: só se `encounter` está INACTIVE. Chama `player.start_traverse(%ExitPoint.global_position)`. Em `player.traverse_finished`: liga `%Wall`, `encounter.start()`
- `signal prompt_changed(visible: bool)` (a fase liga ao aviso na tela; o texto "[E] Atravessar" fica num `Label3D` filho da névoa)
- Em `encounter.defeated`: esconde `%Fog`, desliga `%Wall` e `%PromptArea`
- Em `area_state.reset_requested`: desliga `%Wall`; se o chefe não foi derrotado, mostra `%Fog` de novo

`Player` (adicionar, sem mudar o combate)
- `set_interactable(target: Node)`; `interact` em `_unhandled_input` chama `target.interact(self)` se houver alvo e o estado for `Idle` ou `Jog`
- `start_traverse(to: Vector3)`: estado novo `PlayerStates.FOG_TRAVERSE` — anda em linha reta até `to` com `AnimNames.JOG` (≈ 1,0 s), sem entrada, sem lock-on; no fim emite `signal traverse_finished` e vai a `Idle`
- Testes: névoa sem jogador perto ignora `interact`; perto → travessia → `%Wall` ligado → `encounter.started`; com encontro ativo não atravessa de novo; `defeated` some; reset volta; jogador fora de `Idle`/`Jog` não interage. **Não apague casos que existem em `test_player.gd`.**

## 3. Onda 2

### B Chefe

**Dono de:** `game/entity/boss/*`, `game/data/boss/*.tres` (exceto `boss_encounter.tres`), `test/test_boss.gd`.

`Boss extends CharacterBody3D` (`boss.tscn`; filhos como `enemy_basic.tscn`: `%Model` = `boss_model.tscn`, `%Health`, `%Posture`, `%Hitbox`, `%AoeHitbox` (esfera ≈ 3,5 m no chão), `%Hurtbox`, `%LockOnPoint`, `%StateMachine`)
- `@export var stats: CharacterStats`, `moveset: BossMoveset`, `encounter: BossEncounter`, `area_state: AreaState`, `target: Node3D`, `rng_seed: int`
- Estados (`BossStates`): `Idle` (parado até `encounter.started`), `Chase`, `Attack` (genérico, recebe o `AttackData`), `Recover`, `PhaseShift`, `PostureBreak`, `Dead`
- `phase: int` (1 ou 2). `choose_attack(distance: float) -> AttackData`: entre os golpes de `attacks_for_phase(phase)` com `in_range(distance)`, um ao acaso (rng); `null` se nenhum (então `Chase`)
- Dano: `%Health.take_damage(attack.damage)`; `%Posture.add(attack.posture_amount())`. **Um golpe isolado não interrompe.** `%Posture.broken` → `PostureBreak` (fora de `PhaseShift` e `Dead`)
- Fase: em `stats.changed`, se `phase == 1` e `moveset.phase_for_ratio(health / max_health) == 2` → `PhaseShift` (uma vez só). Em `PhaseShift`: `%Hurtbox.invulnerable = true`, `BOSS_PHASE_SHIFT`, no fim `phase = 2`, `invulnerable = false`
- `aoe_enabled`/`aoe_disabled` ligam `%AoeHitbox` com o `AttackData` do golpe atual
- Morte: `Dead`, `DEATH`, `encounter.defeat()`, sai de `Groups.LOCKABLE`, sem colisão (como `EnemyBasic.die()`)
- Reset (`area_state.reset_requested`): se `encounter.is_defeated()` não faz nada; senão volta à posição inicial, `phase = 1`, `%Posture.reset()`, `Idle`, e chama `encounter.reset()`
- Dados: `boss_stats.tres` (vida ≈ 600), 6 `AttackData` (`boss_overhead.tres` …) com `reach`/`min_reach` (investida e salto: `min_reach` ≈ 4 m), `boss_moveset.tres`
- Testes: escolha por fase e distância (rng com semente); `null` fora de alcance; fase 2 uma vez só em 50 %; invencível em `PhaseShift`; golpe isolado não muda o estado; quebra de postura → `PostureBreak`; morte → `encounter.defeated`; reset volta à fase 1; reset depois da vitória não faz nada; parado sem `started`

## 4. Onda 3 (sessão principal)

`game/level/arena_m2.tscn` + `arena_m2.gd`: `bind_ui(hud, death_screen)` como `arena_m1.gd`, mais `hud.bind_boss(...)`. A `VictoryScreen` fica na fase (o `Main` não muda). Sala do M1 + porta com `FogGate` + sala do chefe ≈ 25 × 25 m.

## 5. Brief do M2

- **Valor:** para o jogador de souls-like, que quer dominar um combate punitivo e justo, o M2 dá um chefe de 2 fases que o jogador aprende, morre para ele e vence.
- **Sinal de sucesso:** eu morro para o chefe nas primeiras tentativas, aprendo os 6 golpes pelo aviso e venço sem tomar dano que eu sinta como injusto.
- **Fora do M2:** música e SFX, fogueira, inimigo com escudo, menus e pausa, save em disco.

| Decisão | Alternativa | Razão |
|---|---|---|
| 3 golpes por fase | 3 no total | Mais padrões para dominar |
| Postura acumulada | Sem stagger; só o pesado | Recompensa a pressão sem tornar o chefe fácil |
| Grito invencível na fase 2 | Onda de choque; sem pausa | Leitura clara da mudança |
| Névoa com `interact`, sem volta | Atravessar livre | Entrada intencional; a ação serve à fogueira no M3 |
| Chefe fica morto até fechar o jogo | Tudo reinicia | Peso da vitória |
| `Superhero_Male` em escala 1,6 | Modelo novo | Sem retarget, sem asset novo |
