class_name State
extends Node
## Base state. The node name is the state id. A state asks for a transition with
## `transition_requested`. The StateMachine (the parent) does the transition.
## Subclasses override only the methods they need.

## Emitted when this state wants the machine to go to the state `to`.
signal transition_requested(to: StringName, msg: Dictionary)


## Called when the machine enters this state. `msg` carries optional data.
func enter(_msg: Dictionary) -> void: # gdlint:ignore-line:empty-function
	pass


## Called when the machine leaves this state.
func exit() -> void: # gdlint:ignore-line:empty-function
	pass


## Called by the machine each physics frame while this state is active.
func physics_update(_delta: float) -> void: # gdlint:ignore-line:empty-function
	pass


## Called by the machine for each input event while this state is active.
func handle_input(_event: InputEvent) -> void: # gdlint:ignore-line:empty-function
	pass


## Shortcut for subclasses.
func request(to: StringName, msg: Dictionary = {}) -> void:
	transition_requested.emit(to, msg)
