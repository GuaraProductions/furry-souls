class_name LocomotionState
extends PlayerState
## Base of Idle, Jog, Sprint and Block. These states start every action.


func handle_input(event: InputEvent) -> void:
	_start_pressed_action(event)


func physics_update(_delta: float) -> void:
	_start_held_action()
