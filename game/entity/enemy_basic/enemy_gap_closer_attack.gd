class_name EnemyGapCloserAttack
extends EnemyAttack
## Gap-closing basic enemy attack: stands and turns toward the target for `turn_time`, then
## rushes forward until the swing ends or the target is within `stop_distance`.

## Seconds of wind-up in which the gap closer still turns toward the target.
@export_range(0.0, 2.0, 0.05) var turn_time: float = 0.4


func _plan(_hit_time: float) -> void:
	_turn_end = turn_time
	_step_start = turn_time
