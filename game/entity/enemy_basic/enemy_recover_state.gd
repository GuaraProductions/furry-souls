class_name EnemyRecoverState
extends EnemyState

var _left: float = 0.0


func enter(_msg: Dictionary) -> void:
	_left = enemy.recover_time
	enemy.play_anim(AnimNames.IDLE)


func physics_update(delta: float) -> void:
	var target: Node3D = enemy.get_target()
	if target != null:
		enemy.turn_toward(target.global_position, delta)
	_left -= delta
	if _left <= 0.0:
		request(EnemyBasicStates.CHASE)
