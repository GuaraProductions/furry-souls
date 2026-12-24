class_name AnimNames
extends RefCounted
## Animation names in the AnimationLibrary of each model (default library "").
## The model scenes rename the source animations to these names.

# Shared by the player and the enemies.
const IDLE: StringName = &"idle"
const JOG: StringName = &"jog"
const HIT: StringName = &"hit"
const DEATH: StringName = &"death"

# Player only.
const SPRINT: StringName = &"sprint"
const ROLL: StringName = &"roll"
const ATTACK_LIGHT_1: StringName = &"attack_light_1"
const ATTACK_LIGHT_2: StringName = &"attack_light_2"
const ATTACK_LIGHT_3: StringName = &"attack_light_3"
const ATTACK_HEAVY: StringName = &"attack_heavy"
const ATTACK_HEAVY_2: StringName = &"attack_heavy_2"
## Light attack from a sprint: a dash slash.
const ATTACK_SPRINT_LIGHT: StringName = &"attack_sprint_light"
## Heavy attack from a sprint: a leap that lands with an area hit.
const ATTACK_SPRINT_HEAVY: StringName = &"attack_sprint_heavy"
const BLOCK: StringName = &"block"
const BLOCK_HIT: StringName = &"block_hit"
const GUARD_BREAK: StringName = &"guard_break"
const DRINK: StringName = &"drink"
## Kneels at the bonfire and stands up.
const REST: StringName = &"rest"
## Thrown to the ground, then stands up.
const KNOCKDOWN: StringName = &"knockdown"
## Lifted off the feet by a hit through a broken guard, falls on the back, then stands up.
const LAUNCHED: StringName = &"launched"
## Held by the boss, thrown over its head to the ground. Ends on the back (tools/build_grab.gd).
const GRABBED: StringName = &"grabbed"
## From the back to the feet.
const STAND_UP: StringName = &"stand_up"

# Basic enemy only.
const ENEMY_ATTACK_A: StringName = &"enemy_attack_a"
const ENEMY_ATTACK_B: StringName = &"enemy_attack_b"
const ENEMY_ATTACK_COMBO: StringName = &"enemy_attack_combo"
const ENEMY_SHOVE: StringName = &"enemy_shove"

# Boss only. Phase 1.
const BOSS_OVERHEAD: StringName = &"boss_overhead"
const BOSS_COMBO: StringName = &"boss_combo"
const BOSS_DASH: StringName = &"boss_dash"
const BOSS_SHOVE: StringName = &"boss_shove"
## Reaches for the player. When the hand closes on nothing, the boss stays open.
const BOSS_GRAB: StringName = &"boss_grab"
## The hand has the player: over the head and to the ground.
const BOSS_GRAB_THROW: StringName = &"boss_grab_throw"
# Boss only. Phase 2.
const BOSS_LEAP: StringName = &"boss_leap"
const BOSS_LONG_COMBO: StringName = &"boss_long_combo"
const BOSS_QUICK_SLASH: StringName = &"boss_quick_slash"
# Boss only. Phase shift (invulnerable) and posture break (opening for the player).
const BOSS_PHASE_SHIFT: StringName = &"boss_phase_shift"
const BOSS_POSTURE_BREAK: StringName = &"boss_posture_break"

const PLAYER_ANIMATIONS: Array[StringName] = [
	IDLE, JOG, HIT, DEATH, SPRINT, ROLL, ATTACK_LIGHT_1, ATTACK_LIGHT_2,
	ATTACK_LIGHT_3, ATTACK_HEAVY, ATTACK_HEAVY_2, ATTACK_SPRINT_LIGHT,
	ATTACK_SPRINT_HEAVY, BLOCK, BLOCK_HIT, GUARD_BREAK, DRINK, KNOCKDOWN,
	LAUNCHED, GRABBED, STAND_UP, REST,
]

const ENEMY_BASIC_ANIMATIONS: Array[StringName] = [
	IDLE, JOG, HIT, DEATH, ENEMY_ATTACK_A, ENEMY_ATTACK_B,
	ENEMY_ATTACK_COMBO, ENEMY_SHOVE,
]

const BOSS_ANIMATIONS: Array[StringName] = [
	IDLE, JOG, DEATH, BOSS_OVERHEAD, BOSS_COMBO, BOSS_DASH, BOSS_LEAP,
	BOSS_LONG_COMBO, BOSS_QUICK_SLASH, BOSS_PHASE_SHIFT, BOSS_POSTURE_BREAK,
	BOSS_SHOVE, BOSS_GRAB, BOSS_GRAB_THROW,
]
