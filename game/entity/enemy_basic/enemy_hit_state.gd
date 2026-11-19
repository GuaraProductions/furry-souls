class_name EnemyHitState
extends EnemyState

const MSG_STAGGER: StringName = &"stagger"

var _left: float = 0.0


func enter(msg: Dictionary) -> void:
	_left = msg.get(MSG_STAGGER, 0.4)
	enemy.play_anim(AnimNames.HIT)


func physics_update(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		request(EnemyBasicStates.CHASE)
