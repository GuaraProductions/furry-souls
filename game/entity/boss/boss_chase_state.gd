class_name BossChaseState
extends BossState
## Walks to the target. Starts an attack as soon as one is in range.
## The walk animation starts with the first step, so an attack in range never blends with it.

var _walking: bool = false


func enter(_msg: Dictionary) -> void:
	_walking = false


func physics_update(delta: float) -> void:
	if not boss.has_living_target():
		request(BossStates.IDLE)
		return
	boss.turn_toward(boss.get_target().global_position, delta)
	var attack: BossAttack = boss.choose_attack(boss.distance_to_target())
	if attack != null:
		request(BossStates.ATTACK, {BossAttackState.MSG_ATTACK: attack})
		return
	if not _walking:
		_walking = true
		boss.play_anim(AnimNames.JOG, CharacterModel.SETTLE_BLEND)
	boss.move_forward(boss.stats.jog_speed, delta)
