class_name RestState
extends ActionState
## Rest at a bonfire. No input, no movement, no lock-on, and no hit gets through.
## Player.rest_finished comes only when the animation ends, not on an interruption.

const KEY_FACING: StringName = &"facing"


func enter(msg: Dictionary) -> void:
	super.enter(msg)
	buffers_input = false
	player.release_lock()
	player.snap_face(msg.get(KEY_FACING, Vector3.ZERO))
	player.hurtbox.invulnerable = true
	_play(AnimNames.REST)


func exit() -> void:
	super.exit()
	player.hurtbox.invulnerable = false


func _end() -> void:
	_fallback_left = -1
	request(PlayerStates.IDLE)
	player.rest_finished.emit()
