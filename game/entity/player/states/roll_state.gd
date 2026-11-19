class_name RollState
extends ActionState

var _direction: Vector3 = Vector3.ZERO
var _speed: float = 0.0


func enter(msg: Dictionary) -> void:
	super.enter(msg)
	player.stamina.spend(player.stats.roll_cost)
	_direction = player.move_direction()
	if _direction.is_zero_approx():
		_direction = -player.global_basis.z
	_direction = _direction.normalized()
	player.snap_face(_direction)
	_speed = player.stats.roll_distance / maxf(_model.animation_length(AnimNames.ROLL), 0.01)
	_bind(_events.iframes_started, _on_iframes_started)
	_bind(_events.iframes_ended, _on_iframes_ended)
	_play(AnimNames.ROLL)


func exit() -> void:
	super.exit()
	player.hurtbox.invulnerable = false


func physics_update(delta: float) -> void:
	super.physics_update(delta)
	player.velocity.x = _direction.x * _speed
	player.velocity.z = _direction.z * _speed


func _on_iframes_started() -> void:
	player.hurtbox.invulnerable = true


func _on_iframes_ended() -> void:
	player.hurtbox.invulnerable = false
