class_name BlockHitState
extends ActionState
## A blocked hit. The player still blocks during the reaction.


func _init() -> void:
	buffers_input = false


func enter(msg: Dictionary) -> void:
	super.enter(msg)
	player.set_guard(true)
	_play(AnimNames.BLOCK_HIT)


func exit() -> void:
	super.exit()
	player.set_guard(false)
