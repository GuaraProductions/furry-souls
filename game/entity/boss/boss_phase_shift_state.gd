class_name BossPhaseShiftState
extends BossState
## The roar that starts phase 2. The boss cannot be hurt here.

var _left: float = 0.0


func enter(_msg: Dictionary) -> void:
	boss.set_invulnerable(true)
	boss.stop()
	boss.play_anim(AnimNames.BOSS_PHASE_SHIFT)
	_left = boss.model_action_length(AnimNames.BOSS_PHASE_SHIFT)


func exit() -> void:
	boss.set_invulnerable(false)


func physics_update(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		boss.finish_phase_shift()
		request(BossStates.CHASE)
