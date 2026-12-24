class_name PlayerInput
extends RefCounted
## Input state of the player: held keys, dodge timing and the input buffer.
## The Player feeds it with events and time. The states read it.

#region State
var buffer: InputBuffer = InputBuffer.new()
var dodge_down: bool = false
var dodge_time: float = 0.0

var _controls: PlayerControls
var _sprint_hold_time: float
var _buffer_window: float
var _block_held: bool = false
#endregion


#region Lifecycle
func _init(controls: PlayerControls, sprint_hold_time: float, buffer_window: float) -> void:
	_controls = controls
	_sprint_hold_time = sprint_hold_time
	_buffer_window = buffer_window
#endregion


#region Public API
func tick(delta: float) -> void:
	if dodge_down:
		dodge_time += delta


## Updates the held keys from an event.
func track(event: InputEvent) -> void:
	if event.is_action(_controls.dodge_run):
		dodge_down = event.is_pressed()
		if event.is_pressed() and not event.is_echo():
			dodge_time = 0.0
	if event.is_action(_controls.block):
		_block_held = event.is_pressed()


## Actions that start on a press (the dodge starts on release).
func pressable_actions() -> Array[StringName]:
	return [_controls.attack_heavy, _controls.attack_light, _controls.use_flask, _controls.block]


## Maps an input action (or the sprint id) to a state id. Empty when unknown.
func state_for(action: StringName) -> StringName:
	if action == _controls.attack_heavy:
		return PlayerStates.HEAVY_ATTACK
	if action == _controls.attack_light:
		return PlayerStates.LIGHT_ATTACK
	if action == _controls.dodge_run:
		return PlayerStates.ROLL
	if action == _controls.block:
		return PlayerStates.BLOCK
	if action == _controls.use_flask:
		return PlayerStates.DRINK
	if action == PlayerStates.SPRINT:
		return PlayerStates.SPRINT
	return &""


func is_block_held() -> bool:
	return _block_held


## True when the dodge key is held long enough to sprint.
func is_sprint_held() -> bool:
	return dodge_down and dodge_time > _sprint_hold_time


## True when the dodge key was released early enough to be a roll.
func is_dodge_tap(event: InputEvent) -> bool:
	return event.is_action_released(_controls.dodge_run) and dodge_time <= _sprint_hold_time


## Remembers a press made during an action state.
func buffer_event(event: InputEvent) -> void:
	for action: StringName in pressable_actions():
		if action != _controls.block and event.is_action_pressed(action, false, true):
			buffer.push(action, _now())
			return
	if is_dodge_tap(event):
		buffer.push(_controls.dodge_run, _now())


func consume_buffer() -> StringName:
	return buffer.consume(_now(), _buffer_window)


## Reads the held keys again. A key released while the game was paused sends no event here.
func sync_held() -> void:
	dodge_down = dodge_down and Input.is_action_pressed(_controls.dodge_run)
	_block_held = _block_held and Input.is_action_pressed(_controls.block)


func reset() -> void:
	dodge_down = false
	dodge_time = 0.0
	_block_held = false
	buffer.clear()
#endregion


#region Helpers
func _now() -> float:
	return Time.get_ticks_msec() * 0.001
#endregion
