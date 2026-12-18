class_name EnemyAttack
extends Node
## One attack of the basic enemy. Put it as a child of the Attack state.
## Base behavior is a melee swing (or multi-hit combo driven by animation events):
## turns toward the target during wind-up, then advances while swinging.

#region Exports
@export var data: AttackData
#endregion

#region State
var _swinging: bool = false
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
	_swinging = false
	enemy.play_anim(data.animation)
	var length: float = enemy.model_animation_length(data.animation)
	_speed = data.move_distance / length if length > 0.0 else 0.0


func physics_update(enemy: EnemyBasic, delta: float) -> void:
	var target: Node3D = enemy.get_target()
	if not _swinging and target != null:
		enemy.turn_toward(target.global_position, delta)
	if _swinging:
		enemy.move_forward(_speed, delta)


func end(enemy: EnemyBasic) -> void:
	enemy.deactivate_hitbox()


func on_hitbox_enabled(enemy: EnemyBasic) -> void:
	_swinging = true
	enemy.activate_hitbox(data)


func on_hitbox_disabled(enemy: EnemyBasic) -> void:
	enemy.deactivate_hitbox()
#endregion
