class_name EnemyChaseState
extends EnemyState
## The walk animation starts with the first step, so an attack in range never blends with it.

var _walking: bool = false


func enter(_msg: Dictionary) -> void:
	_walking = false


func physics_update(delta: float) -> void:
	var target: Node3D = enemy.get_target()
	if target == null:
		return
	if not enemy.is_target_in_influence():
		request(EnemyBasicStates.RETURN)
		return
	enemy.turn_toward(target.global_position, delta)
	var attack: EnemyAttack = enemy.choose_attack(enemy.distance_to_target())
	if attack != null:
		request(EnemyBasicStates.ATTACK, {EnemyAttackState.MSG_ATTACK: attack})
		return
	if not _walking:
		_walking = true
		enemy.play_anim(AnimNames.JOG, CharacterModel.SETTLE_BLEND)
	enemy.move_forward(enemy.stats.jog_speed, delta)
