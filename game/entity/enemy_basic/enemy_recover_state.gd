class_name EnemyRecoverState
extends EnemyState
## Short pause after an attack.

## Seconds of the pause.
@export_range(0.0, 5.0, 0.05) var recover_time: float = 0.6

var _left: float = 0.0


func enter(_msg: Dictionary) -> void:
	_left = recover_time
	enemy.play_anim(AnimNames.IDLE)


func physics_update(delta: float) -> void:
	var target: Node3D = enemy.get_target()
	if target != null:
		enemy.turn_toward(target.global_position, delta)
	_left -= delta
	if _left <= 0.0:
		request(EnemyBasicStates.CHASE)
