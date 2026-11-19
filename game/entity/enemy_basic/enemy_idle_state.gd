class_name EnemyIdleState
extends EnemyState


func enter(_msg: Dictionary) -> void:
	enemy.play_anim(AnimNames.IDLE)


func physics_update(_delta: float) -> void:
	if enemy.distance_to_target() <= enemy.detect_range:
		request(EnemyBasicStates.CHASE)
