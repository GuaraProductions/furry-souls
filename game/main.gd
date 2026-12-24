class_name Main
extends Node
## Root scene. Shows the title screen, loads the level for each new game, gives it
## the shared UI (HUD, death screen) and binds the developer tools to it.
## Flow: title -> "Jogar" -> level -> pause -> "Sair" -> title.

#region Exports
@export var map_to_load: PackedScene
## The main menu with its 3D background.
@export var title_to_load: PackedScene
@export var controls: PlayerControls
#endregion

#region State
var level: AreaPrincipal

@onready var _hud: Hud = %Hud
@onready var _death_screen: DeathScreen = %DeathScreen
@onready var _pause_menu: PauseMenu = %PauseMenu
@onready var _dev_tools: DevTools = %DevTools
#endregion


#region Lifecycle
func _ready() -> void:
	set_process(false)
	if map_to_load == null or title_to_load == null or controls == null:
		push_warning("Main: map_to_load, title_to_load or controls is not set.")
		return
	_pause_menu.restart_requested.connect(_on_pause_menu_restart_requested)
	_pause_menu.quit_to_menu_requested.connect(_on_pause_menu_quit_to_menu_requested)
	_show_title()


func _unhandled_input(event: InputEvent) -> void:
	if level == null or _death_screen.is_playing():
		return
	if event.is_action_pressed(controls.pause):
		get_viewport().set_input_as_handled()
		_pause_menu.open()
#endregion


#region Helpers
func _show_title() -> void:
	_hud.visible = false
	var title: MainMenu = title_to_load.instantiate() as MainMenu
	title.play_requested.connect(_on_title_play_requested.bind(title))
	title.quit_requested.connect(get_tree().quit)
	add_child(title)
#endregion


#region Signal Handlers
# call-depth:ignore the level wires its own boss into the HUD, so Main does not know the boss
func _on_title_play_requested(title: MainMenu) -> void:
	title.queue_free()
	level = map_to_load.instantiate() as AreaPrincipal
	add_child(level)
	level.bind_ui(_hud, _death_screen)
	_hud.visible = true
	_dev_tools.bind(level)


func _on_pause_menu_restart_requested() -> void:
	level.area_state.request_reset()


func _on_pause_menu_quit_to_menu_requested() -> void:
	_dev_tools.bind(null)
	_hud.set_lock_target(null)
	_hud.bind_boss(null, null)
	level.queue_free()
	level = null
	_show_title()
#endregion
