class_name EnemyHitState
extends EnemyState

const MSG_STAGGER: StringName = &"stagger"

## Stagger seconds when the message has no MSG_STAGGER value.
@export_range(0.0, 3.0, 0.05) var default_stagger_time: float = 0.4

var _left: float = 0.0


func enter(msg: Dictionary) -> void:
	_left = msg.get(MSG_STAGGER, default_stagger_time)
	enemy.stop()
	enemy.get_model().play_for(AnimNames.HIT, _left)


func physics_update(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		request(EnemyBasicStates.CHASE)
