class_name PlayerState
extends State
## Base of the player states. `_bind` connects a signal that `exit` removes.

@onready var player: Player = owner as Player
@onready var _model: CharacterModel = %Model
@onready var _events: AnimationEvents = _model.get_events()

var _bound_signals: Array[Signal] = []
var _bound_handlers: Array[Callable] = []


func exit() -> void:
	for index: int in _bound_signals.size():
		if _bound_signals[index].is_connected(_bound_handlers[index]):
			_bound_signals[index].disconnect(_bound_handlers[index])
	_bound_signals.clear()
	_bound_handlers.clear()


## Starts the action of a press event. False when the event starts nothing.
func _start_pressed_action(event: InputEvent) -> bool:
	for action: StringName in player.input_state.pressable_actions():
		if event.is_action_pressed(action, false, true):
			return player.try_action(action)
	if player.input_state.is_dodge_tap(event):
		return player.try_action(player.controls.dodge_run)
	return false


## Starts block or sprint when its key is held. False when neither starts.
func _start_held_action() -> bool:
	if player.input_state.is_block_held() and player.try_action(player.controls.block):
		return true
	if player.input_state.is_sprint_held() and not player.move_input().is_zero_approx():
		return player.try_action(PlayerStates.SPRINT)
	return false


func _bind(source: Signal, handler: Callable) -> void:
	source.connect(handler)
	_bound_signals.append(source)
	_bound_handlers.append(handler)
