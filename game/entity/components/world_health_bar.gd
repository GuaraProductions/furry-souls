class_name WorldHealthBar
extends MeshInstance3D
## Health bar over a character's head. The shader turns the quad to the camera.
## Shows only while the character is hurt and alive. Reads `stats` and listens to `changed`.

## Instance shader parameter: fill from 0.0 to 1.0. Per instance, so enemies do not share it.
const RATIO_PARAM: StringName = &"ratio"

@export var stats: CharacterStats


## Health as a fraction of the maximum, clamped to 0..1. A maximum of 0 gives 0.
static func fill_ratio(health: float, max_health: float) -> float:
	if max_health <= 0.0:
		return 0.0
	return clampf(health / max_health, 0.0, 1.0)


## True when the character took damage and is still alive.
static func should_show(health: float, max_health: float) -> bool:
	return health > 0.0 and health < max_health


func _ready() -> void:
	set_process(false)
	set_physics_process(false)
	if stats == null:
		push_warning("WorldHealthBar: stats is null.")
		visible = false
		return
	stats.changed.connect(_on_stats_changed)
	_refresh()


func _refresh() -> void:
	set_instance_shader_parameter(RATIO_PARAM, fill_ratio(stats.health, stats.max_health))
	visible = should_show(stats.health, stats.max_health)


func _on_stats_changed() -> void:
	_refresh()
