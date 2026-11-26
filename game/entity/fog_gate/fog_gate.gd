class_name FogGate
extends Node3D
## Fog door of a boss room. The player interacts to cross it. The crossing starts the encounter.

## Emitted when the "[E] Atravessar" prompt must show or hide.
signal prompt_changed(visible: bool)

@export var encounter: BossEncounter
@export var area_state: AreaState

@onready var _fog: Node3D = %Fog
@onready var _prompt_area: Area3D = %PromptArea
@onready var _wall: StaticBody3D = %Wall
@onready var _exit_point: Marker3D = %ExitPoint
@onready var _prompt: Label3D = %Prompt


func _ready() -> void:
	set_process(false)
	set_physics_process(false)
	_prompt_area.collision_layer = 0
	_prompt_area.collision_mask = PhysicsLayers.PLAYER_BODY
	_set_wall(false)
	_prompt.visible = false
	if encounter == null or area_state == null:
		push_warning("FogGate: encounter or area_state is null.")
		return
	_prompt_area.body_entered.connect(_on_prompt_area_body_entered)
	_prompt_area.body_exited.connect(_on_prompt_area_body_exited)
	encounter.defeated.connect(_on_encounter_defeated)
	area_state.reset_requested.connect(_on_area_state_reset_requested)


func is_wall_on() -> bool:
	return _wall.collision_layer != 0


## Called by the player. Crosses the fog when the encounter has not started.
func interact(player: Player) -> void:
	if encounter == null or encounter.status != BossEncounter.Status.INACTIVE:
		return
	_set_prompt(false)
	player.traverse_finished.connect(_on_player_traverse_finished, CONNECT_ONE_SHOT)
	player.start_traverse(_exit_point.global_position)


func _set_wall(on: bool) -> void:
	_wall.collision_layer = PhysicsLayers.WORLD if on else 0


func _set_prompt(shown: bool) -> void:
	if _prompt.visible == shown:
		return
	_prompt.visible = shown
	prompt_changed.emit(shown)


func _on_prompt_area_body_entered(body: Node3D) -> void:
	if body is Player and encounter.status == BossEncounter.Status.INACTIVE:
		(body as Player).set_interactable(self)
		_set_prompt(true)


func _on_prompt_area_body_exited(body: Node3D) -> void:
	if body is Player:
		(body as Player).set_interactable(null)
		_set_prompt(false)


func _on_player_traverse_finished() -> void:
	_set_wall(true)
	encounter.start()


func _on_encounter_defeated() -> void:
	_fog.visible = false
	_set_wall(false)
	_prompt_area.set_deferred("monitoring", false)
	_set_prompt(false)


func _on_area_state_reset_requested() -> void:
	_set_wall(false)
	if not encounter.is_defeated():
		_fog.visible = true
		_prompt_area.set_deferred("monitoring", true)
