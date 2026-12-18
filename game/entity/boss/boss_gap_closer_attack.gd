class_name BossGapCloserAttack
extends BossAttack
## Gap-closing boss attack: turns toward the target for `turn_time`, then rushes
## forward until within `stop_distance`.

## Seconds of wind-up in which the gap closer still turns toward the target.
@export_range(0.0, 2.0, 0.05) var turn_time: float = 0.4

var _elapsed: float = 0.0


func begin(boss: Boss) -> void:
	super.begin(boss)
	_elapsed = 0.0


func physics_update(boss: Boss, delta: float) -> void:
	_elapsed += delta
	var target: Node3D = boss.get_target()
	if _elapsed < turn_time and target != null:
		boss.turn_toward(target.global_position, delta)
	if _elapsed >= turn_time and boss.distance_to_target() > stop_distance:
		boss.move_forward(_speed, delta)
