class_name EnemyRecoverState
extends EnemyState
## Follow-through of an attack: the attack animation plays to its end, then a soft
## blend to idle. Ends when the animation and `recover_time` are both over.

## Shortest time in this state, in seconds. Idle fills it when the animation ends first.
@export_range(0.0, 5.0, 0.05) var recover_time: float = 0.6

var _left: float = 0.0
var _follow_left: float = 0.0


func enter(_msg: Dictionary) -> void:
	_left = recover_time
	enemy.move_forward(0.0, 0.0)
	_follow_left = enemy.model_time_left()
	if _follow_left <= 0.0:
		enemy.play_anim(AnimNames.IDLE, CharacterModel.SETTLE_BLEND)


func physics_update(delta: float) -> void:
	_left -= delta
	if _follow_left > 0.0:
		_follow_left -= delta
		if _follow_left <= 0.0 and _left > 0.0:
			enemy.play_anim(AnimNames.IDLE, CharacterModel.SETTLE_BLEND)
	else:
		# The feet are planted during the follow-through: turn only in idle.
		var target: Node3D = enemy.get_target()
		if target != null:
			enemy.turn_toward(target.global_position, delta)
	if _left <= 0.0 and _follow_left <= 0.0:
		request(EnemyBasicStates.CHASE)
