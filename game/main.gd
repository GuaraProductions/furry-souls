class_name Main
extends Node
## Root scene. Loads the level and gives it the shared UI (HUD and death screen).

const LEVEL_SCENE: PackedScene = preload("uid://ex3qmvrwbdqy")

var level: ArenaM1

@onready var _hud: Hud = %Hud
@onready var _death_screen: DeathScreen = %DeathScreen


func _ready() -> void:
	set_process(false)
	level = LEVEL_SCENE.instantiate() as ArenaM1
	add_child(level)
	level.bind_ui(_hud, _death_screen)
