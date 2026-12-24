class_name AreaPrincipal
extends Node3D
## Blockout of the main map. Same flow as ArenaM1,
## plus the abyss (a body that falls into the KillZone dies) and the boss fight:
## fog gate -> BossEncounter.started -> boss bar; boss death -> victory screen.

#region Exports
@export var area_state: AreaState
@export var controls: PlayerControls
@export var encounter: BossEncounter
#endregion

#region State
@onready var _player: Player = %Player
@onready var _spawn: RespawnPoint = %PlayerSpawn
@onready var _kill_zone: KillZone = %KillZone
@onready var _boss: Boss = %Boss
@onready var _victory_screen: VictoryScreen = %VictoryScreen

var _hud: Hud
var _death_screen: DeathScreen
#endregion


#region Lifecycle
func _enter_tree() -> void:
	# Each load of the area is a new game. Do it before the boss and the fog gate are ready.
	if encounter != null:
		encounter.start_new_game()


func _ready() -> void:
	set_process(false)
	if area_state == null or controls == null or encounter == null:
		push_warning("AreaPrincipal: area_state, controls or encounter is not set.")
		return
	_spawn.target = _player
	_spawn.place_target()
	_player.died.connect(_on_player_died)
	_player.lock_target_changed.connect(_on_player_lock_target_changed)
	_kill_zone.body_fell.connect(_on_kill_zone_body_fell)
	encounter.defeated.connect(_on_encounter_defeated)
	_boss.impact_landed.connect(_on_boss_impact_landed)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _exit_tree() -> void:
	# The encounter is a shared .tres: it outlives this scene.
	if encounter != null and encounter.defeated.is_connected(_on_encounter_defeated):
		encounter.defeated.disconnect(_on_encounter_defeated)


func _unhandled_input(event: InputEvent) -> void:
	# Capture the mouse again after the window lost focus.
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
#endregion


#region Public API
## The parent (Main) calls this after it adds the level to the tree.
func bind_ui(hud: Hud, death_screen: DeathScreen) -> void:
	if hud == null or death_screen == null:
		push_warning("AreaPrincipal: hud or death_screen is null.")
		return
	_hud = hud
	_death_screen = death_screen
	_death_screen.reset_point_reached.connect(_on_death_screen_reset_point_reached)
	_death_screen.sequence_finished.connect(_on_death_screen_sequence_finished)
	_hud.bind_boss(encounter, _boss.stats)
#endregion


#region Signal Handlers
func _on_kill_zone_body_fell(body: Node3D) -> void:
	if body is Player:
		(body as Player).kill()
	elif body is EnemyBasic:
		(body as EnemyBasic).kill()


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


func _on_boss_impact_landed(origin: Vector3, attack: AttackData) -> void:
	_player.feel_impact(origin, attack)


func _on_encounter_defeated() -> void:
	_victory_screen.start()
#endregion
