class_name BossChaseState
extends BossState
## Walks to the target. Starts an attack as soon as one is in range.
## The walk animation starts with the first step, so an attack in range never blends with it.

## A player on the ground is not attacked: the boss waits at this distance for the stand-up.
@export_range(0.5, 6.0, 0.1) var wait_distance: float = 3.0

var _walking: bool = false
var _waiting: bool = false


func enter(_msg: Dictionary) -> void:
	_walking = false
	_waiting = false


func physics_update(delta: float) -> void:
	if not boss.has_living_target():
		request(BossStates.IDLE)
		return
	boss.turn_toward(boss.get_target().global_position, delta)
	if PlayerStates.is_in(boss.get_target(), PlayerStates.KNOCKDOWN) and boss.distance_to_target() <= wait_distance:
		_wait()
		return
	var attack: BossAttack = boss.choose_attack(boss.distance_to_target())
	if attack != null and not PlayerStates.is_in(boss.get_target(), PlayerStates.KNOCKDOWN):
		request(BossStates.ATTACK, {BossAttackState.MSG_ATTACK: attack})
		return
	if not _walking:
		_walking = true
		_waiting = false
		boss.play_anim(AnimNames.JOG, CharacterModel.SETTLE_BLEND)
	boss.move_forward(boss.stats.jog_speed, delta)


func _wait() -> void:
	boss.stop()
	_walking = false
	if not _waiting:
		_waiting = true
		boss.play_anim(AnimNames.IDLE, CharacterModel.SETTLE_BLEND)
