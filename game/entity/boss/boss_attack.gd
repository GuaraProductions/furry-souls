class_name BossAttack
extends Node
## One boss attack. Put it as a child of the Attack state.
## Base behavior is a melee swing: stands and turns toward the target during wind-up,
## then steps forward with the swing until within `stop_distance`. Subclass for specialized
## movement (gap closer, leap).

#region Constants & Signals
const PHASE_1: int = 1
const PHASE_2: int = 2
#endregion

#region Exports
@export var data: AttackData
## True: only used when the target stays glued for too long (CrowdTimer). It then goes before
## the other attacks.
@export var when_crowded: bool = false
## True: can also start at once when the guard of the player breaks (GuardPunisher), in any phase.
@export var punishes_guard_break: bool = false
## Seconds of the blend into the attack. Longer = a softer start of the warning.
@export_range(0.0, 1.0, 0.05) var blend_time: float = CharacterModel.DEFAULT_BLEND
## Phases in which the AI can choose this attack.
@export_flags("Phase 1", "Phase 2") var phases: int = PHASE_1
## Stops moving forward when this close to the target.
@export_range(0.0, 5.0, 0.1) var stop_distance: float = 1.5
## The step starts this many seconds before the first hit of the swing. Before it, the feet stay in place.
@export_range(0.0, 1.0, 0.05) var step_lead: float = 0.3
#endregion

#region State
var _elapsed: float = 0.0
var _turn_end: float = 0.0
var _step_start: float = 0.0
var _step_end: float = 0.0
var _speed: float = 0.0
#endregion


#region Lifecycle
func _ready() -> void:
	if data == null:
		push_warning("BossAttack '%s': data is null." % name)
#endregion


#region Public API
## True when the attack is used in `phase` (1 or 2) and reaches `distance`.
func is_available(phase: int, distance: float) -> bool:
	return data != null and is_in_phase(phase) and data.in_range(distance)


func is_in_phase(phase: int) -> bool:
	return phase >= 1 and (phases & (1 << (phase - 1))) != 0


func begin(boss: Boss) -> void:
	_elapsed = 0.0
	boss.stop()
	boss.play_anim(data.animation, blend_time)
	var window: Vector2 = boss.model_swing_window(data.animation)
	_step_end = window.y
	_plan(window.x)
	var duration: float = _step_end - _step_start
	_speed = data.move_distance / duration if duration > 0.0 else 0.0


func physics_update(boss: Boss, delta: float) -> void:
	_elapsed += delta
	var target: Node3D = boss.get_target()
	if _elapsed < _turn_end and target != null:
		boss.turn_toward(target.global_position, delta)
	var stepping: bool = _elapsed >= _step_start and _elapsed < _step_end
	if stepping and boss.distance_to_target() > stop_distance:
		boss.move_forward(_speed, delta)
	else:
		boss.stop()


func end(boss: Boss) -> void:
	boss.deactivate_hitboxes()


func on_hitbox_enabled(boss: Boss) -> void:
	boss.activate_hitbox(data)


func on_hitbox_disabled(boss: Boss) -> void:
	boss.deactivate_hitbox()


func on_aoe_enabled(boss: Boss) -> void:
	boss.activate_aoe(data)


func on_aoe_disabled(boss: Boss) -> void:
	boss.deactivate_aoe()


func on_took_off(_boss: Boss) -> void:
	pass
#endregion


#region Helpers
## Sets when the turn ends and the step starts. `hit_time` is the first hitbox_on.
func _plan(hit_time: float) -> void:
	_turn_end = hit_time
	_step_start = maxf(hit_time - step_lead, 0.0)
#endregion
