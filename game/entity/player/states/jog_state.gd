class_name JogState
extends LocomotionState


func enter(_msg: Dictionary) -> void:
	_model.play(AnimNames.JOG, CharacterModel.SETTLE_BLEND)


func physics_update(delta: float) -> void:
	super.physics_update(delta)
	if player.state_machine.current != self:
		return
	if player.move_input().is_zero_approx():
		request(PlayerStates.IDLE)
		return
	player.apply_move(player.stats.jog_speed, delta)
	player.face_default(delta)
