class_name BossPostureBreakState
extends BossState
## The boss is stunned after the posture breaks.

var _left: float = 0.0


func enter(_msg: Dictionary) -> void:
	boss.play_anim(AnimNames.BOSS_POSTURE_BREAK)
	_left = boss.model_animation_length(AnimNames.BOSS_POSTURE_BREAK)


func physics_update(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		request(BossStates.CHASE)
