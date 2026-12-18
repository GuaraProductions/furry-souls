class_name EnemyGapCloserAttack
extends EnemyAttack
## Gap-closing basic enemy attack: turns toward the target for `turn_time`, then
## lunges forward until within `stop_distance`.

## Seconds of wind-up in which the gap closer still turns toward the target.
@export_range(0.0, 2.0, 0.05) var turn_time: float = 0.4
## Stops moving forward when this close to the target.
@export_range(0.0, 5.0, 0.1) var stop_distance: float = 1.4

var _elapsed: float = 0.0


func begin(enemy: EnemyBasic) -> void:
	super.begin(enemy)
	_elapsed = 0.0


func physics_update(enemy: EnemyBasic, delta: float) -> void:
	_elapsed += delta
	var target: Node3D = enemy.get_target()
	if _elapsed < turn_time and target != null:
		enemy.turn_toward(target.global_position, delta)
	if _elapsed >= turn_time and enemy.distance_to_target() > stop_distance:
		enemy.move_forward(_speed, delta)
