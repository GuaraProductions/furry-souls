class_name KnockdownState
extends ActionState
## A heavy hit threw the player to the ground. The player cannot act and cannot
## be hit until the stand-up ends.
## With KEY_LAUNCHER, the hit came through a broken guard: it lifts the player off the feet,
## like an uppercut, and throws the body away from the attacker.

#region Exports
@export_group("Launch")
## Highest point of the flight, in meters.
@export_range(0.0, 3.0, 0.05) var launch_height: float = 0.6
## Meters that the body flies away from the attacker.
@export_range(0.0, 6.0, 0.1) var launch_distance: float = 2.2
#endregion

#region State
var _flight: float = 0.0
var _flight_left: float = 0.0
var _direction: Vector3 = Vector3.ZERO
#endregion


#region Lifecycle
func _init() -> void:
	buffers_input = false


func enter(msg: Dictionary) -> void:
	super.enter(msg)
	player.hurtbox.invulnerable = true
	_flight_left = 0.0
	var launcher: Node3D = msg.get(PlayerStates.KEY_LAUNCHER) as Node3D
	if launcher == null:
		_play(AnimNames.KNOCKDOWN)
	else:
		_launch(player.global_position - launcher.global_position)


func exit() -> void:
	super.exit()
	player.land()
	player.hurtbox.invulnerable = false


func physics_update(delta: float) -> void:
	super.physics_update(delta)
	if _flight_left <= 0.0:
		return
	var step: float = minf(delta, _flight_left)
	var speed: float = launch_distance / _flight * step / delta
	player.velocity.x = _direction.x * speed
	player.velocity.z = _direction.z * speed
	_flight_left -= delta
	if _flight_left <= 0.0:
		player.land()
#endregion


#region Helpers
func _launch(away: Vector3) -> void:
	_direction = Vector3(away.x, 0.0, away.z).normalized()
	player.snap_face(-_direction)
	_play(AnimNames.LAUNCHED)
	# The body reaches the ground at body_fall.
	_flight = maxf(_model.event_time(AnimNames.LAUNCHED, AnimationEvents.METHOD_BODY_FALL), 0.1)
	_flight_left = _flight
	player.launch(LeapArc.launch_speed(launch_height, _flight), LeapArc.gravity(launch_height, _flight))
#endregion
