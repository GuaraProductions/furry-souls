class_name EnemyChaseState
extends EnemyState
## The walk animation starts with the first step, so an attack in range never blends with it.

## A player on the ground is not attacked: the enemy waits at this distance for the stand-up.
@export_range(0.5, 6.0, 0.1) var wait_distance: float = 2.0

var _walking: bool = false
var _waiting: bool = false


func enter(_msg: Dictionary) -> void:
	_walking = false
	_waiting = false


func physics_update(delta: float) -> void:
	var target: Node3D = enemy.get_target()
	if target == null:
		return
	if not enemy.is_target_in_influence():
		request(EnemyBasicStates.RETURN)
		return
	enemy.turn_toward(target.global_position, delta)
	if PlayerStates.is_in(target, PlayerStates.KNOCKDOWN) and enemy.distance_to_target() <= wait_distance:
		_wait()
		return
	var attack: EnemyAttack = enemy.choose_attack(enemy.distance_to_target())
	if attack != null and not PlayerStates.is_in(target, PlayerStates.KNOCKDOWN):
		request(EnemyBasicStates.ATTACK, {EnemyAttackState.MSG_ATTACK: attack})
		return
	if not _walking:
		_walking = true
		_waiting = false
		enemy.play_anim(AnimNames.JOG, CharacterModel.SETTLE_BLEND)
	enemy.move_forward(enemy.stats.jog_speed, delta)


func _wait() -> void:
	enemy.stop()
	_walking = false
	if not _waiting:
		_waiting = true
		enemy.play_anim(AnimNames.IDLE, CharacterModel.SETTLE_BLEND)
