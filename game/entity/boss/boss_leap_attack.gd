class_name BossLeapAttack
extends BossAttack
## Leaping boss attack: turns on the ground until `took_off`, flies in a parabolic
## arc toward the target, and lands on `aoe_enabled`.

#region State
var _airborne: bool = false
#endregion


#region Public API
func begin(boss: Boss) -> void:
	super.begin(boss)
	_airborne = false


func physics_update(boss: Boss, delta: float) -> void:
	if _airborne:
		boss.move_forward(_speed, delta)
		return
	boss.stop()
	var target: Node3D = boss.get_target()
	if target != null:
		boss.turn_toward(target.global_position, delta)


func end(boss: Boss) -> void:
	if _airborne:
		boss.land()
		_airborne = false
	super.end(boss)


func on_took_off(boss: Boss) -> void:
	var flight: float = _flight_time(boss)
	if flight <= 0.0:
		push_warning("BossLeapAttack: '%s' needs takeoff and aoe_on events." % data.animation)
		return
	_speed = maxf(boss.distance_to_target() - stop_distance, 0.0) / flight
	boss.launch(
		LeapArc.launch_speed(data.leap_height, flight),
		LeapArc.gravity(data.leap_height, flight),
	)
	_airborne = true


func on_aoe_enabled(boss: Boss) -> void:
	if _airborne:
		boss.land()
		_airborne = false
	super.on_aoe_enabled(boss)
#endregion


#region Helpers
## Flight time from takeoff to impact (aoe_on). 0.0 when an event is missing.
func _flight_time(boss: Boss) -> float:
	var takeoff: float = boss.model_event_time(data.animation, AnimationEvents.METHOD_TAKEOFF)
	var impact: float = boss.model_event_time(data.animation, AnimationEvents.METHOD_AOE_ON)
	if takeoff < 0.0 or impact <= takeoff:
		return 0.0
	return impact - takeoff
#endregion
