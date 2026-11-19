class_name InputBuffer
extends RefCounted
## Remembers the last action press and its time. `consume` gives it back once.

var _action: StringName = &""
var _time: float = 0.0


func push(action: StringName, time: float) -> void:
	_action = action
	_time = time


## Returns the buffered action if it is at most `max_age` seconds old. Empties the buffer.
func consume(now: float, max_age: float) -> StringName:
	var action: StringName = _action
	_action = &""
	if action == &"" or now - _time > max_age:
		return &""
	return action


func clear() -> void:
	_action = &""
