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
const ATTACK_HEAVY: StringName = &"attack_heavy"
const BLOCK: StringName = &"block"
const BLOCK_HIT: StringName = &"block_hit"
const GUARD_BREAK: StringName = &"guard_break"
const DRINK: StringName = &"drink"

# Basic enemy only.
const ENEMY_ATTACK_A: StringName = &"enemy_attack_a"
const ENEMY_ATTACK_B: StringName = &"enemy_attack_b"

# Boss only. Phase 1.
const BOSS_OVERHEAD: StringName = &"boss_overhead"
const BOSS_COMBO: StringName = &"boss_combo"
const BOSS_DASH: StringName = &"boss_dash"
# Boss only. Phase 2.
const BOSS_LEAP: StringName = &"boss_leap"
const BOSS_LONG_COMBO: StringName = &"boss_long_combo"
const BOSS_HOOK: StringName = &"boss_hook"
# Boss only. Phase shift (invulnerable) and posture break (opening for the player).
const BOSS_PHASE_SHIFT: StringName = &"boss_phase_shift"
const BOSS_POSTURE_BREAK: StringName = &"boss_posture_break"

const PLAYER_ANIMATIONS: Array[StringName] = [
	IDLE, JOG, HIT, DEATH, SPRINT, ROLL, ATTACK_LIGHT_1, ATTACK_LIGHT_2,
	ATTACK_HEAVY, BLOCK, BLOCK_HIT, GUARD_BREAK, DRINK,
]

const ENEMY_BASIC_ANIMATIONS: Array[StringName] = [
	IDLE, JOG, HIT, DEATH, ENEMY_ATTACK_A, ENEMY_ATTACK_B,
]

const BOSS_ANIMATIONS: Array[StringName] = [
	IDLE, JOG, DEATH, BOSS_OVERHEAD, BOSS_COMBO, BOSS_DASH, BOSS_LEAP,
	BOSS_LONG_COMBO, BOSS_HOOK, BOSS_PHASE_SHIFT, BOSS_POSTURE_BREAK,
]
