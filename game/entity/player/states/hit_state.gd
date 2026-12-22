class_name HitState
extends PlayerState
## Stagger for `attack.stagger_time`. No action.

var _remaining: float = 0.0


func enter(msg: Dictionary) -> void:
	var attack: AttackData = msg.get(PlayerStates.KEY_ATTACK) as AttackData
	_remaining = attack.stagger_time if attack != null else 0.0
	player.input_state.buffer.clear()
	_model.play_for(AnimNames.HIT, _remaining)


func physics_update(delta: float) -> void:
	_remaining -= delta
	if _remaining <= 0.0:
		request(PlayerStates.IDLE)
