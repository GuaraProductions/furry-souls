class_name Main
extends Node
## Root scene. Loads the level, gives it the shared UI (HUD and death screen)
## and binds the developer tools to it.
@export var map_to_load: PackedScene

var level: Node3D

@onready var _hud: Hud = %Hud
@onready var _death_screen: DeathScreen = %DeathScreen
@onready var _dev_tools: DevTools = %DevTools


func _ready() -> void:
	set_process(false)
	if map_to_load == null:
		push_warning("Main: map_to_load is not set.")
		return
	level = map_to_load.instantiate()
	add_child(level)
	level.bind_ui(_hud, _death_screen)
	_dev_tools.bind(level as AreaPrincipal)
