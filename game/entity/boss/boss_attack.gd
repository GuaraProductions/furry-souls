class_name BossAttack
extends Node
## One boss attack. Put it as a child of the Attack state.
## The node holds the attack data and the phases in which the AI can use it.

const PHASE_1: int = 1
const PHASE_2: int = 2

@export var data: AttackData
## Phases in which the AI can choose this attack.
@export_flags("Phase 1", "Phase 2") var phases: int = PHASE_1


func _ready() -> void:
	if data == null:
		push_warning("BossAttack '%s': data is null." % name)


## True when the attack is used in `phase` (1 or 2) and reaches `distance`.
func is_available(phase: int, distance: float) -> bool:
	return data != null and is_in_phase(phase) and data.in_range(distance)


func is_in_phase(phase: int) -> bool:
	return phase >= 1 and (phases & (1 << (phase - 1))) != 0
