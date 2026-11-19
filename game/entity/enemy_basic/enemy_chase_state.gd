class_name EnemyChaseState
extends EnemyState


func enter(_msg: Dictionary) -> void:
	enemy.play_anim(AnimNames.JOG)


func physics_update(delta: float) -> void:
	var target: Node3D = enemy.get_target()
	if target == null:
		return
	enemy.turn_toward(target.global_position, delta)
	if enemy.distance_to_target() <= enemy.max_reach():
		request(EnemyBasicStates.ATTACK)
		return
	enemy.move_forward(enemy.stats.jog_speed, delta)
