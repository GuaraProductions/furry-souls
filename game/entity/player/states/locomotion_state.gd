class_name LocomotionState
extends PlayerState
## Base of Idle, Jog, Sprint and Block. These states start every action.


func handle_input(event: InputEvent) -> void:
	var controls: PlayerControls = player.controls
	for action: StringName in player.input_state.pressable_actions():
		if event.is_action_pressed(action, false, true):
			player.try_action(action)
			return
	if player.input_state.is_dodge_tap(event):
		player.try_action(controls.dodge_run)


func physics_update(_delta: float) -> void:
	if player.input_state.is_block_held() and player.try_action(player.controls.block):
		return
	if player.input_state.is_sprint_held() and not player.move_input().is_zero_approx():
		player.try_action(PlayerStates.SPRINT)
