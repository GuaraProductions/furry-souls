class_name EnemyAttack
extends Node
## One attack of the basic enemy. Put it as a child of the Attack state.
## Base behavior is a melee swing (or multi-hit combo driven by animation events):
## stands and turns toward the target during wind-up, then steps forward with the swing.

#region Exports
@export var data: AttackData
## True: only used when the target stays glued for too long (CrowdTimer). It then goes before
## the other attacks.
@export var when_crowded: bool = false
## True: can also start at once when the guard of the player breaks (GuardPunisher).
@export var punishes_guard_break: bool = false
## Seconds of the blend into the attack. Longer = a softer start of the warning.
@export_range(0.0, 1.0, 0.05) var blend_time: float = CharacterModel.DEFAULT_BLEND
## Stops moving forward when this close to the target.
@export_range(0.0, 5.0, 0.1) var stop_distance: float = 1.1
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
		push_warning("EnemyAttack '%s': data is null." % name)
#endregion


#region Public API
## True when the attack reaches `distance`.
func is_available(distance: float) -> bool:
	return data != null and data.in_range(distance)


## The reach of the attack. 0 without data.
func reach() -> float:
	return data.reach if data != null else 0.0


func begin(enemy: EnemyBasic) -> void:
	_elapsed = 0.0
	enemy.stop()
	enemy.play_anim(data.animation, blend_time)
	var window: Vector2 = enemy.get_model().swing_window(data.animation)
	_step_end = window.y
	_plan(window.x)
	var duration: float = _step_end - _step_start
	_speed = data.move_distance / duration if duration > 0.0 else 0.0


func physics_update(enemy: EnemyBasic, delta: float) -> void:
	_elapsed += delta
	var target: Node3D = enemy.get_target()
	if _elapsed < _turn_end and target != null:
		enemy.turn_toward(target.global_position, delta)
	var stepping: bool = _elapsed >= _step_start and _elapsed < _step_end
	if stepping and enemy.distance_to_target() > stop_distance:
		enemy.move_forward(_speed, delta)
	else:
		enemy.stop()


func end(enemy: EnemyBasic) -> void:
	enemy.deactivate_hitbox()


func on_hitbox_enabled(enemy: EnemyBasic) -> void:
	enemy.activate_hitbox(data)


func on_hitbox_disabled(enemy: EnemyBasic) -> void:
	enemy.deactivate_hitbox()
#endregion


#region Helpers
## Sets when the turn ends and the step starts. `hit_time` is the first hitbox_on.
func _plan(hit_time: float) -> void:
	_turn_end = hit_time
	_step_start = maxf(hit_time - step_lead, 0.0)
#endregion
