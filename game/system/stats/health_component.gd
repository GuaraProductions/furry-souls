class_name HealthComponent
extends Node
## Health and flask rules. Writes `health` and `flask_charges` on the stats resource.

#region Constants & Signals
signal damaged(amount: float)
signal healed(amount: float)
signal died
signal restored
#endregion

#region Exports
@export var stats: CharacterStats
@export var area_state: AreaState
#endregion

#region State
## Debug hook (dev console `god`): while true, `take_damage` does nothing.
var invulnerable: bool = false
#endregion


#region Lifecycle
func _ready() -> void:
	set_process(false)
	set_physics_process(false)
	if stats == null:
		push_warning("HealthComponent: stats is null.")
		return
	stats.reset_health()
	if area_state == null:
		push_warning("HealthComponent: area_state is null.")
		return
	area_state.reset_requested.connect(_on_area_state_reset_requested)
#endregion


#region Public API
func take_damage(amount: float) -> void:
	if invulnerable or stats == null or stats.is_dead():
		return
	stats.health -= amount
	damaged.emit(amount)
	if stats.is_dead():
		died.emit()


func heal(amount: float) -> void:
	if stats == null or stats.is_dead() or stats.is_full_health():
		return
	
	var before: float = stats.health
	stats.health += amount
	healed.emit(stats.health - before)


## Uses one flask charge. Does not heal. Returns false with 0 charges or full health.
func use_flask() -> bool:
	if stats == null or stats.flask_charges <= 0 or stats.is_full_health():
		return false
	stats.flask_charges -= 1
	return true
#endregion


#region Signal Handlers
func _on_area_state_reset_requested() -> void:
	if stats == null:
		return
	stats.reset_health()
	restored.emit()
#endregion
