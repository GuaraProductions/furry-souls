class_name EnemyAttack
extends Node
## One attack of the basic enemy. Put it as a child of the Attack state.

@export var data: AttackData


func _ready() -> void:
	if data == null:
		push_warning("EnemyAttack '%s': data is null." % name)


## True when the attack reaches `distance`.
func is_available(distance: float) -> bool:
	return data != null and data.in_range(distance)


## The reach of the attack. 0 without data.
func reach() -> float:
	return data.reach if data != null else 0.0
