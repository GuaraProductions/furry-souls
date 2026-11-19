class_name BlockState
extends LocomotionState
## Hold block. Walk at half jog speed. The guard flags are set by Player.set_guard.

const WALK_FACTOR: float = 0.5


func enter(_msg: Dictionary) -> void:
	_model.play(AnimNames.BLOCK)
	player.set_guard(true)


func exit() -> void:
	super.exit()
	player.set_guard(false)


func physics_update(delta: float) -> void:
	if not player.input_state.is_block_held():
		request(PlayerStates.IDLE)
		return
	player.apply_move(player.stats.jog_speed * WALK_FACTOR, delta)
	player.face_default(delta)
