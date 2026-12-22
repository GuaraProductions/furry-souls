class_name CrowdTimer
extends Node
## Counts how long the target stays glued to this fighter. When it stays too long, the
## fighter uses its answers to crowding (attacks with `when_crowded`).
## The owner calls `tick` each physics frame and `reset` when an answer starts.

#region Exports
## The target is glued inside this flat distance, in meters.
@export_range(0.5, 6.0, 0.1) var near_distance: float = 1.7
## Seconds glued before the fighter answers.
@export_range(0.5, 15.0, 0.1) var limit: float = 2.5
## Seconds that the count loses for each second away from the fighter.
@export_range(0.0, 5.0, 0.1) var cool_rate: float = 1.0
#endregion

#region State
var _count: float = 0.0
#endregion


#region Public API
func tick(distance: float, delta: float) -> void:
	var change: float = delta if distance <= near_distance else -delta * cool_rate
	_count = clampf(_count + change, 0.0, limit)


func is_crowded() -> bool:
	return _count >= limit


func reset() -> void:
	_count = 0.0
#endregion
