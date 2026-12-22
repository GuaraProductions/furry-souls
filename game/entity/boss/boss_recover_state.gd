class_name BossRecoverState
extends BossState
## Follow-through of an attack: the attack animation plays to its end, then a soft
## blend to idle. The boss is open here. Ends when the animation and `recover_time` are both over.

## Shortest time in this state, in seconds. Idle fills it when the animation ends first.
@export_range(0.0, 5.0, 0.05) var recover_time: float = 0.8

var _left: float = 0.0
var _follow_left: float = 0.0


func enter(_msg: Dictionary) -> void:
	_left = recover_time
	boss.stop()
	_follow_left = boss.model_time_left()
	if _follow_left <= 0.0:
		boss.play_anim(AnimNames.IDLE, CharacterModel.SETTLE_BLEND)


func physics_update(delta: float) -> void:
	_left -= delta
	if _follow_left > 0.0:
		_follow_left -= delta
		if _follow_left <= 0.0 and _left > 0.0:
			boss.play_anim(AnimNames.IDLE, CharacterModel.SETTLE_BLEND)
	else:
		# The feet are planted during the follow-through: turn only in idle.
		var target: Node3D = boss.get_target()
		if target != null:
			boss.turn_toward(target.global_position, delta)
	if _left <= 0.0 and _follow_left <= 0.0:
		request(BossStates.CHASE)
