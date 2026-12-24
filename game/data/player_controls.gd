class_name PlayerControls
extends Resource
## Names of the InputMap actions. Consumers receive this resource with @export
## and never write an action name as a literal string.

#region Exports
@export_group("Movement")
@export var move_forward: StringName = &"move_forward"
@export var move_back: StringName = &"move_back"
@export var move_left: StringName = &"move_left"
@export var move_right: StringName = &"move_right"
## Tap = roll. Hold = sprint.
@export var dodge_run: StringName = &"dodge_run"

@export_group("Combat")
@export var attack_light: StringName = &"attack_light"
## Shift + left mouse. Check it before attack_light, with exact_match = true.
@export var attack_heavy: StringName = &"attack_heavy"
@export var block: StringName = &"block"
@export var use_flask: StringName = &"use_flask"

@export_group("World")
## E. Fog gate (M2), bonfire (M3).
@export var interact: StringName = &"interact"

@export_group("Menu")
## Esc. Opens and closes the pause menu.
@export var pause: StringName = &"pause"

@export_group("Camera")
@export var lock_on: StringName = &"lock_on"
@export var target_next: StringName = &"target_next"
@export var target_previous: StringName = &"target_previous"

@export_group("Debug")
## Backquote (physical key left of 1). Opens the developer console.
@export var dev_console: StringName = &"dev_console"
#endregion


#region Public API
## Returns every action name in this resource.
func all_actions() -> Array[StringName]:
	return [
		move_forward, move_back, move_left, move_right, dodge_run,
		attack_light, attack_heavy, block, use_flask, interact,
		lock_on, target_next, target_previous, pause, dev_console,
	]


## Returns the action names that are not in the InputMap.
func missing_actions() -> Array[StringName]:
	var missing: Array[StringName] = []
	for action: StringName in all_actions():
		if not InputMap.has_action(action):
			missing.append(action)
	return missing
#endregion
