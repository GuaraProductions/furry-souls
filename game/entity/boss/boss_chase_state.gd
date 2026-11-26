class_name BossChaseState
extends BossState
## Walks to the target. Starts an attack as soon as one is in range.


func enter(_msg: Dictionary) -> void:
	boss.play_anim(AnimNames.JOG)


func physics_update(delta: float) -> void:
	var target: Node3D = boss.get_target()
	if target == null:
		return
	boss.turn_toward(target.global_position, delta)
	var attack: AttackData = boss.choose_attack(boss.distance_to_target())
	if attack != null:
		request(BossStates.ATTACK, {BossAttackState.MSG_ATTACK: attack})
		return
	boss.move_forward(boss.stats.jog_speed, delta)
