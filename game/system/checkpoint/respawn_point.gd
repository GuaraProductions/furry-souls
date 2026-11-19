class_name RespawnPoint
extends Marker3D
## Puts a target at this marker when the area resets.

@export var area_state: AreaState
@export var target: Node3D


func _ready() -> void:
	if area_state == null:
		push_warning("RespawnPoint '%s': area_state is not set." % name)
		return
	area_state.reset_requested.connect(_on_area_state_reset_requested)


func place_target() -> void:
	if target == null:
		return
	target.global_transform = global_transform
	if target is CharacterBody3D:
		(target as CharacterBody3D).velocity = Vector3.ZERO


func _on_area_state_reset_requested() -> void:
	place_target()
