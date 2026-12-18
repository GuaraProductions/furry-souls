class_name StaminaComponent
extends Node
## Stamina rules. The owner calls `tick()` each physics frame. This node does not process by itself.

#region Constants & Signals
## Emitted when stamina drops to 0 from above 0.
signal exhausted
#endregion

#region Exports
@export var stats: CharacterStats
@export var area_state: AreaState
#endregion

#region State
## Multiplier of the regen rate. Blocking sets 0.5.
var regen_multiplier: float = 1.0
## Debug hook (dev console `god`): while true, `spend` does not lower the stamina.
var infinite: bool = false

var _time_since_spend: float = 0.0
#endregion


#region Lifecycle
func _ready() -> void:
	set_process(false)
	set_physics_process(false)
	if stats == null:
		push_warning("StaminaComponent: stats is null.")
		return
	stats.reset_stamina()
	if area_state == null:
		push_warning("StaminaComponent: area_state is null.")
		return
	area_state.reset_requested.connect(_on_area_state_reset_requested)
#endregion


#region Public API
## True when stamina is above 0 (an action with low stamina still happens).
func can_act() -> bool:
	return stats != null and stats.stamina > 0.0


func spend(amount: float) -> void:
	if stats == null or infinite:
		return
	_time_since_spend = 0.0
	_lower(amount)


func drain(rate: float, delta: float) -> void:
	spend(rate * delta)


func tick(delta: float) -> void:
	if stats == null:
		return
	var before: float = _time_since_spend
	_time_since_spend += delta
	var regen_time: float = _time_since_spend - maxf(before, stats.stamina_regen_delay)
	if regen_time <= 0.0 or stats.stamina >= stats.max_stamina:
		return
	stats.stamina += stats.stamina_regen_rate * regen_multiplier * regen_time
#endregion


#region Helpers
func _lower(amount: float) -> void:
	var was_above_zero: bool = stats.stamina > 0.0
	stats.stamina -= amount
	if was_above_zero and stats.stamina <= 0.0:
		exhausted.emit()
#endregion


#region Signal Handlers
func _on_area_state_reset_requested() -> void:
	if stats == null:
		return
	stats.reset_stamina()
	_time_since_spend = 0.0
#endregion
