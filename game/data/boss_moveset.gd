class_name BossMoveset
extends Resource
## The attacks of a boss for each phase, the phase threshold and the posture rules.

@export_group("Attacks")
@export var phase_1: Array[AttackData] = []
@export var phase_2: Array[AttackData] = []

@export_group("Phase")
## Health ratio (health / max_health) at which phase 2 starts. 0.5 = 50 %.
@export_range(0.05, 0.95, 0.05) var phase_threshold: float = 0.5

@export_group("Posture")
## Posture damage that breaks the posture.
@export_range(1.0, 1000.0, 1.0) var max_posture: float = 120.0
## Posture lost per second after the delay.
@export_range(0.0, 500.0, 1.0) var posture_decay_rate: float = 30.0
## Seconds without a hit before the posture starts to go down.
@export_range(0.0, 10.0, 0.1) var posture_decay_delay: float = 2.0


## The attacks of the phase (1 or 2). A phase above 2 uses phase 2.
func attacks_for_phase(phase: int) -> Array[AttackData]:
	return phase_1 if phase <= 1 else phase_2


## The phase for a health ratio: 1 above the threshold, 2 at or below it.
func phase_for_ratio(health_ratio: float) -> int:
	return 1 if health_ratio > phase_threshold else 2
