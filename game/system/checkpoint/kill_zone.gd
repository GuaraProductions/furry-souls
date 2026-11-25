class_name KillZone
extends Area3D
## Box under the level. A player or enemy body that enters it fell off the map.

signal body_fell(body: Node3D)

@export_group("Shape")
@export var size: Vector3 = Vector3(10.0, 2.0, 10.0)

@onready var _shape: CollisionShape3D = %Shape


func _ready() -> void:
	set_process(false)
	set_physics_process(false)
	collision_layer = 0
	collision_mask = PhysicsLayers.PLAYER_BODY | PhysicsLayers.ENEMY_BODY
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	_shape.shape = box
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	body_fell.emit(body)
