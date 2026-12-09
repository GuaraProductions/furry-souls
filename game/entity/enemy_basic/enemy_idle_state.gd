class_name EnemyIdleState
extends EnemyState


func enter(_msg: Dictionary) -> void:
	enemy.play_anim(AnimNames.IDLE)


func physics_update(_delta: float) -> void:
	if enemy.can_engage_target():
		request(EnemyBasicStates.CHASE)
