class_name Bonfire
extends Node3D
## Bonfire. The player interacts to rest. At the end of the rest the area resets.

#region Exports
@export var area_state: AreaState
#endregion

#region State
var _near: Player

@onready var _prompt_area: Area3D = %PromptArea
@onready var _prompt: Label3D = %Prompt
#endregion


#region Lifecycle
func _ready() -> void:
	set_process(false)
	set_physics_process(false)
	_prompt_area.collision_layer = 0
	_prompt_area.collision_mask = PhysicsLayers.PLAYER_BODY
	_prompt.visible = false
	if area_state == null:
		push_warning("Bonfire: area_state is null.")
		return
	_prompt_area.body_entered.connect(_on_prompt_area_body_entered)
	_prompt_area.body_exited.connect(_on_prompt_area_body_exited)
	area_state.reset_requested.connect(_on_area_state_reset_requested)
#endregion


#region Public API
## Called by the player. Rests, facing the fire.
func interact(player: Player) -> void:
	if area_state == null:
		return
	_prompt.visible = false
	if not player.rest_finished.is_connected(_on_player_rest_finished):
		player.rest_finished.connect(_on_player_rest_finished, CONNECT_ONE_SHOT)
	player.start_rest(global_position - player.global_position)
#endregion


#region Signal Handlers
func _on_prompt_area_body_entered(body: Node3D) -> void:
	if body is Player:
		_near = body as Player
		_near.set_interactable(self)
		_prompt.visible = true


func _on_prompt_area_body_exited(body: Node3D) -> void:
	if body is Player:
		(body as Player).clear_interactable(self)
		_near = null
		_prompt.visible = false


func _on_player_rest_finished() -> void:
	area_state.request_reset()


## Every reset ends here, also the one of a finished rest. An interrupted rest must
## not stay connected. A player that leaves the area after the reset hides the prompt.
func _on_area_state_reset_requested() -> void:
	if is_instance_valid(_near) and _near.rest_finished.is_connected(_on_player_rest_finished):
		_near.rest_finished.disconnect(_on_player_rest_finished)
	_prompt.visible = is_instance_valid(_near)
#endregion
