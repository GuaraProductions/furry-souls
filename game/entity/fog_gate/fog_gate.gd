class_name FogGate
extends Node3D
## Fog door of a boss room. The player interacts to cross it. The crossing starts the encounter.

#region Constants & Signals
## Emitted when the "[E] Atravessar" prompt must show or hide.
signal prompt_changed(visible: bool)
#endregion

#region Exports
@export var encounter: BossEncounter
@export var area_state: AreaState
#endregion

#region State
@onready var _fog: Node3D = %Fog
@onready var _prompt_area: Area3D = %PromptArea
@onready var _wall: CollisionShape3D = %Shape
@onready var _exit_point: Marker3D = %ExitPoint
@onready var _prompt: Label3D = %Prompt
@onready var _loop: AudioStreamPlayer3D = %FogLoop
@onready var _pass: AudioStreamPlayer3D = %FogPass
#endregion


#region Lifecycle
func _ready() -> void:
	set_process(false)
	set_physics_process(false)
	_prompt_area.collision_layer = 0
	_prompt_area.collision_mask = PhysicsLayers.PLAYER_BODY
	_set_collidable(true)
	_prompt.visible = false
	if encounter == null or area_state == null:
		push_warning("FogGate: encounter or area_state is null.")
		return
	_prompt_area.body_entered.connect(_on_prompt_area_body_entered)
	_prompt_area.body_exited.connect(_on_prompt_area_body_exited)
	encounter.defeated.connect(_on_encounter_defeated)
	area_state.reset_requested.connect(_on_area_state_reset_requested)
#endregion


#region Public API
func is_wall_on() -> bool:
	return not _wall.disabled


## Called by the player. Crosses the fog when the encounter has not started.
func interact(player: Player) -> void:
	if encounter == null or encounter.status != BossEncounter.Status.INACTIVE:
		return
	_set_prompt(false)
	_set_collidable(false)
	# A reset in the middle of a crossing leaves the old connection.
	if not player.traverse_finished.is_connected(_on_player_traverse_finished):
		player.traverse_finished.connect(_on_player_traverse_finished, CONNECT_ONE_SHOT)
	_pass.play()
	player.start_traverse(_exit_point.global_position)
#endregion


#region Helpers
func _set_collidable(on: bool) -> void:
	_wall.disabled = not on


func _set_prompt(shown: bool) -> void:
	if _prompt.visible == shown:
		return
	_prompt.visible = shown
	prompt_changed.emit(shown)
#endregion


#region Signal Handlers
func _on_prompt_area_body_entered(body: Node3D) -> void:
	if body is Player and encounter.status == BossEncounter.Status.INACTIVE:
		(body as Player).set_interactable(self)
		_set_prompt(true)


func _on_prompt_area_body_exited(body: Node3D) -> void:
	if body is Player:
		(body as Player).set_interactable(null)
		_set_prompt(false)


func _on_player_traverse_finished() -> void:
	_set_collidable(true)
	encounter.start()


func _on_encounter_defeated() -> void:
	_fog.visible = false
	_loop.stop()
	_set_collidable(false)
	_prompt_area.set_deferred("monitoring", false)
	_set_prompt(false)


func _on_area_state_reset_requested() -> void:
	_set_collidable(not encounter.is_defeated())
	if not encounter.is_defeated():
		_fog.visible = true
		if not _loop.playing:
			_loop.play()
		_prompt_area.set_deferred("monitoring", true)
#endregion
