class_name GrabbedState
extends ActionState
## The hand of the boss holds the player. The boss throws the player to the ground, the slam
## does the damage, then the player stands up. The player cannot act or be hit by anything else.
## The clip holds the swing of the body. This state moves the player from the grip point to
## the landing point, both measured from the boss.

#region Exports
@export_group("Path")
## Place of the player in the space of the boss at the catch (printed by tools/build_grab.gd).
@export var grip_point: Vector3 = Vector3(0.0, 0.0, -1.23)
## Place of the player in the space of the boss at the slam (printed by tools/build_grab.gd).
@export var landing_point: Vector3 = Vector3(0.42, 0.0, -1.01)
## Seconds from the catch to the slam (printed by tools/build_grab.gd).
@export_range(0.1, 3.0, 0.01) var throw_time: float = 0.82
## Seconds in which the hand pulls the player to the grip point.
@export_range(0.0, 0.5, 0.01) var pull_time: float = 0.12

@export_group("Safety")
## The player gets free when the slam does not come this many seconds after `throw_time`.
@export_range(0.1, 2.0, 0.1) var slam_grace: float = 0.4
#endregion

#region State
var _holder: Node3D
var _start: Vector3 = Vector3.ZERO
var _elapsed: float = 0.0
var _slammed: bool = false
var _standing: bool = false
#endregion


#region Lifecycle
func _init() -> void:
	buffers_input = false


func enter(msg: Dictionary) -> void:
	super.enter(msg)
	_holder = msg.get(PlayerStates.KEY_ATTACKER) as Node3D
	_start = player.global_position
	_elapsed = 0.0
	_slammed = false
	_standing = false
	player.hurtbox.invulnerable = true
	_bind(player.hurtbox.hit_received, _on_hurtbox_hit_received)
	_play(AnimNames.GRABBED)


func exit() -> void:
	super.exit()
	_holder = null
	player.hurtbox.invulnerable = false


func physics_update(delta: float) -> void:
	super.physics_update(delta)
	if _slammed:
		return
	_elapsed += delta
	if not is_instance_valid(_holder) or _elapsed > throw_time + slam_grace:
		player.state_machine.transition_to(PlayerStates.KNOCKDOWN)
		return
	_follow_hand(delta)
#endregion


#region Helpers
func _follow_hand(delta: float) -> void:
	var local: Vector3 = grip_point.lerp(landing_point, minf(_elapsed / throw_time, 1.0))
	var place: Vector3 = _holder.global_transform * local
	if _elapsed < pull_time:
		place = _start.lerp(place, _elapsed / pull_time)
	player.velocity.x = (place.x - player.global_position.x) / delta
	player.velocity.z = (place.z - player.global_position.z) / delta
	player.snap_face(_holder.global_basis.z)


func _end() -> void:
	if _standing:
		super._end()
		return
	_standing = true
	_play(AnimNames.STAND_UP)
#endregion


#region Signal Handlers
## The slam. The Player takes the damage, and a lethal slam goes to Dead.
func _on_hurtbox_hit_received(_attack: AttackData, _attacker: Node3D) -> void:
	_slammed = true
	player.hurtbox.invulnerable = true
#endregion
