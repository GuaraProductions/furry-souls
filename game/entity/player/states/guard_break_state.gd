class_name GuardBreakState
extends ActionState
## Stamina ran out while blocking. The player cannot act.


func _init() -> void:
	buffers_input = false


func enter(msg: Dictionary) -> void:
	super.enter(msg)
	_play(AnimNames.GUARD_BREAK)
