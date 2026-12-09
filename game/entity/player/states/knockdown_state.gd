class_name KnockdownState
extends ActionState
## A heavy hit threw the player to the ground. The player cannot act and cannot
## be hit until the stand-up ends.


func _init() -> void:
	buffers_input = false


func enter(msg: Dictionary) -> void:
	super.enter(msg)
	player.hurtbox.invulnerable = true
	_play(AnimNames.KNOCKDOWN)


func exit() -> void:
	super.exit()
	player.hurtbox.invulnerable = false
