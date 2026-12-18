class_name PlayerLeapAttack
extends PlayerAttack
## Leaping player attack: leaves the ground at `took_off`, flies forward in an arc
## toward the lock-on target (or straight ahead), and lands at `aoe_enabled`.

#region Exports
## With a lock-on target, a leap lands this far from the target.
@export_range(0.0, 5.0, 0.1) var leap_stop_distance: float = 1.2
#endregion

#region State
var _leap_speed: float = 0.0
var _airborne: bool = false
#endregion


#region Public API
func begin(player: Player, model: CharacterModel) -> void:
	super.begin(player, model)
	_leap_speed = 0.0
	_airborne = false


func physics_update(player: Player, _delta: float) -> void:
	if not _airborne:
		return
	var forward: Vector3 = -player.global_basis.z
	player.velocity.x = forward.x * _leap_speed
	player.velocity.z = forward.z * _leap_speed


func end(player: Player) -> void:
	if _airborne:
		player.land()
		_airborne = false
	super.end(player)


func on_took_off(player: Player, model: CharacterModel) -> void:
	var flight: float = _flight_time(model)
	if flight <= 0.0:
		push_warning("PlayerLeapAttack: '%s' needs takeoff and aoe_on events." % data.animation)
		return
	_leap_speed = _leap_distance(player) / flight
	player.launch(
		LeapArc.launch_speed(data.leap_height, flight),
		LeapArc.gravity(data.leap_height, flight),
	)
	_airborne = true


func on_aoe_enabled(player: Player) -> void:
	if _airborne:
		player.land()
		_airborne = false
	super.on_aoe_enabled(player)
#endregion


#region Helpers
## Ground distance of a leap: move_distance, shorter when the lock-on target is closer.
func _leap_distance(player: Player) -> float:
	if not player.has_lock():
		return data.move_distance
	var to_target: Vector3 = player.lock_direction()
	var flat: float = Vector2(to_target.x, to_target.z).length()
	return clampf(flat - leap_stop_distance, 0.0, data.move_distance)


## Seconds from takeoff to impact (aoe_on). 0.0 when an event is missing.
func _flight_time(model: CharacterModel) -> float:
	var takeoff: float = model.event_time(data.animation, AnimationEvents.METHOD_TAKEOFF)
	var impact: float = model.event_time(data.animation, AnimationEvents.METHOD_AOE_ON)
	if takeoff < 0.0 or impact <= takeoff:
		return 0.0
	return impact - takeoff
#endregion
