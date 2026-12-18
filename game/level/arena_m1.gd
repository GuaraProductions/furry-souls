class_name ArenaM1
extends Node3D
## M1 duel arena. Wires the player, the HUD, the death screen and the area reset.
## Flow: player died -> HUD hides, death screen starts -> at 8 s the area resets
## (AreaState) -> at 9 s the HUD comes back.

#region Exports
@export var area_state: AreaState
@export var controls: PlayerControls
#endregion

#region State
@onready var _player: Player = %Player
@onready var _spawn: RespawnPoint = %PlayerSpawn

var _hud: Hud
var _death_screen: DeathScreen
#endregion


#region Lifecycle
func _ready() -> void:
	set_process(false)
	if area_state == null or controls == null:
		push_warning("ArenaM1: area_state or controls is not set.")
		return
	_spawn.target = _player
	_spawn.place_target()
	_player.died.connect(_on_player_died)
	_player.lock_target_changed.connect(_on_player_lock_target_changed)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if controls == null:
		return
	if event.is_action_pressed(controls.quit_debug):
		get_tree().quit()
		return
	# Capture the mouse again after the window lost focus.
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
#endregion


#region Public API
## The parent (Main) calls this after it adds the level to the tree.
func bind_ui(hud: Hud, death_screen: DeathScreen) -> void:
	if hud == null or death_screen == null:
		push_warning("ArenaM1: hud or death_screen is null.")
		return
	_hud = hud
	_death_screen = death_screen
	_death_screen.reset_point_reached.connect(_on_death_screen_reset_point_reached)
	_death_screen.sequence_finished.connect(_on_death_screen_sequence_finished)
#endregion


#region Signal Handlers
func _on_player_died() -> void:
	if _hud == null or _death_screen == null:
		return
	_hud.visible = false
	_hud.set_lock_target(null)
	_death_screen.start()


func _on_player_lock_target_changed(target: Node3D) -> void:
	if _hud != null:
		_hud.set_lock_target(target)


func _on_death_screen_reset_point_reached() -> void:
	area_state.request_reset()


func _on_death_screen_sequence_finished() -> void:
	_hud.visible = true
#endregion
