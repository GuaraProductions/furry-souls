class_name AreaPrincipal
extends Node3D
## Blockout of the main map (docs/mapas/principal/). Same flow as ArenaM1,
## plus the abyss: a body that falls into the KillZone dies.

@export var area_state: AreaState
@export var controls: PlayerControls

@onready var _player: Player = %Player
@onready var _spawn: RespawnPoint = %PlayerSpawn
@onready var _kill_zone: KillZone = %KillZone
@onready var _hud: Hud = %Hud
@onready var _death_screen: DeathScreen = %DeathScreen


func _ready() -> void:
	set_process(false)
	if area_state == null or controls == null:
		push_warning("AreaPrincipal: area_state or controls is not set.")
		return
	_spawn.target = _player
	_spawn.place_target()
	_player.died.connect(_on_player_died)
	_player.lock_target_changed.connect(_on_player_lock_target_changed)
	_death_screen.reset_point_reached.connect(_on_death_screen_reset_point_reached)
	_death_screen.sequence_finished.connect(_on_death_screen_sequence_finished)
	_kill_zone.body_fell.connect(_on_kill_zone_body_fell)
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


func _on_kill_zone_body_fell(body: Node3D) -> void:
	if body is Player:
		(body as Player).kill()
	elif body is EnemyBasic:
		(body as EnemyBasic).kill()


func _on_player_died() -> void:
	_hud.visible = false
	_hud.set_lock_target(null)
	_death_screen.start()


func _on_player_lock_target_changed(target: Node3D) -> void:
	_hud.set_lock_target(target)


func _on_death_screen_reset_point_reached() -> void:
	area_state.request_reset()


func _on_death_screen_sequence_finished() -> void:
	_hud.visible = true
