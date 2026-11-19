class_name SprintState
extends LocomotionState


func enter(_msg: Dictionary) -> void:
	_model.play(AnimNames.SPRINT)


func physics_update(delta: float) -> void:
	player.stamina.drain(player.stats.sprint_cost_per_second, delta)
	if not player.stamina.can_act():
		player.input_state.dodge_down = false
	if not player.input_state.dodge_down or player.move_input().is_zero_approx():
		request(PlayerStates.JOG)
		return
	player.apply_move(player.stats.sprint_speed, delta)
	player.face(player.move_direction(), delta)
