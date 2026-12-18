class_name BossAttack
extends Node
## One boss attack. Put it as a child of the Attack state.
## Base behavior is a melee swing: turns toward the target during wind-up, then
## advances while swinging until within `stop_distance`. Subclass for specialized
## movement (gap closer, leap).

#region Constants & Signals
const PHASE_1: int = 1
const PHASE_2: int = 2
#endregion

#region Exports
@export var data: AttackData
## Phases in which the AI can choose this attack.
@export_flags("Phase 1", "Phase 2") var phases: int = PHASE_1
## Stops moving forward when this close to the target.
@export_range(0.0, 5.0, 0.1) var stop_distance: float = 1.5
#endregion

#region State
var _swinging: bool = false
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
	_swinging = false
	boss.play_anim(data.animation)
	var length: float = boss.model_animation_length(data.animation)
	_speed = data.move_distance / length if length > 0.0 else 0.0


func physics_update(boss: Boss, delta: float) -> void:
	var target: Node3D = boss.get_target()
	if not _swinging and target != null:
		boss.turn_toward(target.global_position, delta)
	if _swinging and boss.distance_to_target() > stop_distance:
		boss.move_forward(_speed, delta)


func end(boss: Boss) -> void:
	boss.deactivate_hitboxes()


func on_hitbox_enabled(boss: Boss) -> void:
	_swinging = true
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
