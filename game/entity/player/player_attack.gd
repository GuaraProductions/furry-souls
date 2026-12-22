class_name PlayerAttack
extends Node
## One player attack. Put it as a child of an AttackState (LightAttack or HeavyAttack).
## Chain attacks play in child order. A sprint attack replaces the first chain
## attack when the player attacks from Sprint.
## Base behavior is a ground swing; subclass for specialized motion (e.g. PlayerLeapAttack).

#region Exports
@export var data: AttackData
## True: played when the attack starts from Sprint. It is not part of the chain.
@export var from_sprint: bool = false
## Part of the attack (before the follow-through) in which a ground attack moves forward.
@export_range(0.0, 1.0, 0.05) var move_portion: float = 0.5
#endregion

#region State
var _time: float = 0.0
var _duration: float = 0.0
#endregion


#region Lifecycle
func _ready() -> void:
	if data == null:
		push_warning("PlayerAttack '%s': data is null." % name)
#endregion


#region Public API
func begin(_player: Player, model: CharacterModel) -> void:
	_time = 0.0
	_duration = model.action_length(data.animation)


func physics_update(player: Player, delta: float) -> void:
	_time += delta
	var window: float = _duration * move_portion
	if window > 0.0 and _time < window:
		var forward: Vector3 = -player.global_basis.z
		player.velocity.x = forward.x * data.move_distance / window
		player.velocity.z = forward.z * data.move_distance / window


func end(player: Player) -> void:
	player.hitbox.deactivate()
	player.aoe_hitbox.deactivate()


func on_hitbox_enabled(player: Player) -> void:
	player.hitbox.activate(data)


func on_hitbox_disabled(player: Player) -> void:
	player.hitbox.deactivate()


func on_took_off(_player: Player, _model: CharacterModel) -> void:
	pass


func on_aoe_enabled(player: Player) -> void:
	player.aoe_hitbox.activate(data)


func on_aoe_disabled(player: Player) -> void:
	player.aoe_hitbox.deactivate()
#endregion
