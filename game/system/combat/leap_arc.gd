class_name LeapArc
extends RefCounted
## Vertical arc of a leap: up to `height` meters and back to the ground in
## `flight_time` seconds. With speed v0 and gravity g: apex = v0^2 / 2g, flight = 2 v0 / g.


## Vertical speed at takeoff. 0.0 when flight_time is not positive.
static func launch_speed(height: float, flight_time: float) -> float:
	if flight_time <= 0.0:
		return 0.0
	return 4.0 * height / flight_time


## Gravity that brings the leap back down at flight_time. 0.0 when flight_time is not positive.
static func gravity(height: float, flight_time: float) -> float:
	if flight_time <= 0.0:
		return 0.0
	return 8.0 * height / (flight_time * flight_time)
