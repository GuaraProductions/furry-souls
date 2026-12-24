class_name CharacterStats
extends Resource
## Values of one character. The maximums are exported. The current state is not exported.
## Each character has its own .tres file. Two characters on the same .tres share the state.

#region Exports
@export_group("Health")
@export_range(1.0, 1000.0, 1.0) var max_health: float = 100.0

@export_group("Stamina")
@export_range(1.0, 500.0, 1.0) var max_stamina: float = 100.0
## Stamina points per second after the regen delay.
@export_range(0.0, 200.0, 1.0) var stamina_regen_rate: float = 45.0
## Seconds without spending before the stamina comes back.
@export_range(0.0, 5.0, 0.05) var stamina_regen_delay: float = 0.6
@export_range(0.0, 100.0, 1.0) var sprint_cost_per_second: float = 12.0
@export_range(0.0, 200.0, 1.0) var roll_cost: float = 20.0

@export_group("Flask")
@export_range(0, 20, 1) var flask_max: int = 3
@export_range(0.0, 1000.0, 1.0) var flask_heal: float = 40.0

@export_group("Movement")
@export_range(0.0, 20.0, 0.1) var jog_speed: float = 4.0
@export_range(0.0, 20.0, 0.1) var sprint_speed: float = 6.5
@export_range(0.0, 20.0, 0.1) var heal_walk_speed: float = 1.2
@export_range(0.0, 10.0, 0.1) var roll_distance: float = 3.5
#endregion

#region State
## Current health. HealthComponent writes it. The setter clamps and emits `changed`.
var health: float = 0.0:
	set(value):
		health = clampf(value, 0.0, max_health)
		emit_changed()

## Current stamina. StaminaComponent writes it. The setter clamps and emits `changed`.
var stamina: float = 0.0:
	set(value):
		stamina = clampf(value, 0.0, max_stamina)
		emit_changed()

## Current flask charges. HealthComponent writes it.
var flask_charges: int = 0:
	set(value):
		flask_charges = clampi(value, 0, flask_max)
		emit_changed()
#endregion


#region Public API
## Sets health and flask charges to the maximum.
func reset_health() -> void:
	health = max_health
	flask_charges = flask_max


## Sets stamina to the maximum.
func reset_stamina() -> void:
	stamina = max_stamina


func is_dead() -> bool:
	return health <= 0.0
	
func is_full_health() -> bool:
	return health >= max_health
	
#endregion
