class_name EnemyDeadState
extends EnemyState


func enter(_msg: Dictionary) -> void:
	enemy.play_anim(AnimNames.DEATH)
	enemy.die()
