class_name DeadState
extends PlayerState
## The player is dead. The state ignores input until `reset_requested`.


func enter(_msg: Dictionary) -> void:
	_model.play(AnimNames.DEATH)
	player.hitbox.deactivate()
	player.set_guard(false)
	player.hurtbox.invulnerable = false
	player.died.emit()
