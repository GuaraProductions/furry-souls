class_name IdleState
extends LocomotionState


func enter(_msg: Dictionary) -> void:
	_model.play(AnimNames.IDLE, CharacterModel.SETTLE_BLEND)


func physics_update(delta: float) -> void:
	super.physics_update(delta)
	if player.state_machine.current != self:
		return
	player.face_default(delta)
	if not player.move_input().is_zero_approx():
		request(PlayerStates.JOG)
