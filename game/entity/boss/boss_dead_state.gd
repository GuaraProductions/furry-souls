class_name BossDeadState
extends BossState


func enter(_msg: Dictionary) -> void:
	boss.play_anim(AnimNames.DEATH)
	boss.die()
