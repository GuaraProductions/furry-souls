class_name DeadState
extends PlayerState
## The player is dead. The state ignores input until `reset_requested`.
## Hits pass through the body: no blood, no sound, no camera shake.


func enter(msg: Dictionary) -> void:
	if not msg.get(PlayerStates.KEY_ON_GROUND, false):
		_model.play(AnimNames.DEATH)
	player.hitbox.deactivate()
	player.set_guard(false)
	player.hurtbox.invulnerable = true
	player.died.emit()


func exit() -> void:
	super.exit()
	player.hurtbox.invulnerable = false
