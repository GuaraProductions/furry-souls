class_name FogTraverseState
extends PlayerState
## Walks straight to a point (through a fog gate). No input, no lock-on.

const KEY_TARGET: StringName = &"target"
const DURATION: float = 1.0

var _direction: Vector3 = Vector3.ZERO
var _speed: float = 0.0
var _time_left: float = 0.0


func enter(msg: Dictionary) -> void:
	var target: Vector3 = msg.get(KEY_TARGET, player.global_position)
	var flat: Vector3 = Vector3(target.x - player.global_position.x, 0.0, target.z - player.global_position.z)
	_speed = flat.length() / DURATION
	_direction = flat.normalized()
	_time_left = DURATION
	player.snap_face(_direction)
	player.release_lock()
	_model.play(AnimNames.JOG)


func physics_update(delta: float) -> void:
	player.velocity.x = _direction.x * _speed
	player.velocity.z = _direction.z * _speed
	_time_left -= delta
	if _time_left <= 0.0:
		request(PlayerStates.IDLE)
		player.traverse_finished.emit()
