class_name CharacterModel
extends Node3D
## Animated character model. The entity calls play() and listens to the
## AnimationEvents signals (get_events()). The model scene holds the imported
## mesh, the AnimationPlayer, the AnimationEvents node and the weapon sockets.

#region Constants & Signals
## Emitted when a non-looping animation reaches its end.
signal animation_finished(anim: StringName)

const DEFAULT_BLEND: float = 0.1
## Softer blend for the way out of an action (to idle or to walking).
const SETTLE_BLEND: float = 0.25
#endregion

#region Exports
@export_group("Hurt flash")
@export var flash_color: Color = Color(0.8, 0.02, 0.02, 0.28)
@export_range(0.0, 1.0, 0.01) var flash_time: float = 0.18

@export_group("Flinch")
## Tilt of the body away from a light hit, in degrees.
@export_range(0.0, 45.0, 1.0) var flinch_angle_deg: float = 9.0
## Seconds from the start of the tilt to the normal pose.
@export_range(0.05, 1.0, 0.01) var flinch_time: float = 0.25
#endregion

#region State
var _flash_material: StandardMaterial3D = StandardMaterial3D.new()
var _flash_tween: Tween
var _flinch_tween: Tween
var _play_speed: float = 1.0
var _body_meshes: Array[MeshInstance3D] = []

@onready var _rest_basis: Basis = basis

@onready var _animation_player: AnimationPlayer = %AnimationPlayer
@onready var _animation_events: AnimationEvents = %AnimationEvents
# Optional: not every model has these sockets.
@onready var _weapon_socket: BoneAttachment3D = get_node_or_null(^"%WeaponSocket")
@onready var _shield_socket: BoneAttachment3D = get_node_or_null(^"%ShieldSocket")
#endregion


#region Lifecycle
func _ready() -> void:
	_animation_player.animation_finished.connect(_on_animation_player_animation_finished)
	_flash_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_flash_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for mesh: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		if mesh.skin != null: # The body, not the weapon or the shield.
			_body_meshes.append(mesh)
#endregion


#region Public API
## Play an animation. A one-shot animation restarts when it is asked again.
func play(anim: StringName, blend: float = DEFAULT_BLEND, speed: float = 1.0) -> void:
	if not _animation_player.has_animation(anim):
		push_warning("CharacterModel: missing animation '%s'" % anim)
		return
	var clip: Animation = _animation_player.get_animation(anim)
	var restart: bool = clip.loop_mode == Animation.LOOP_NONE \
			and _animation_player.assigned_animation == anim
	_play_speed = speed
	_animation_player.play(anim, blend, speed)
	if restart:
		_animation_player.seek(0.0, true)


## Plays a one-shot animation faster or slower, so that it lasts `seconds`.
func play_for(anim: StringName, seconds: float) -> void:
	var length: float = animation_length(anim)
	play(anim, DEFAULT_BLEND, length / seconds if length > 0.0 and seconds > 0.0 else 1.0)


## Holds the pose (true) or goes on (false). Used for the hit-stop.
func set_frozen(frozen: bool) -> void:
	_animation_player.speed_scale = 0.0 if frozen else 1.0


## Colors the body with `flash_color`, then fades it out in `flash_time`.
func flash() -> void:
	if _flash_tween != null:
		_flash_tween.kill()
	_flash_material.albedo_color = flash_color
	_set_overlay(_flash_material)
	_flash_tween = create_tween()
	_flash_tween.tween_property(_flash_material, ^"albedo_color:a", 0.0, flash_time)
	_flash_tween.tween_callback(_set_overlay.bind(null))


## A short tilt of the body toward `direction` (world space). The animation goes on.
func flinch(direction: Vector3) -> void:
	var flat: Vector3 = Vector3(direction.x, 0.0, direction.z)
	if flat.is_zero_approx():
		return
	var parent: Node3D = get_parent_node_3d()
	var frame: Basis = parent.global_basis.orthonormalized() if parent != null else Basis.IDENTITY
	var axis: Vector3 = frame.inverse() * Vector3.UP.cross(flat.normalized())
	if _flinch_tween != null:
		_flinch_tween.kill()
	_flinch_tween = create_tween()
	_flinch_tween.tween_method(_tilt.bind(axis), 0.0, 1.0, flinch_time * 0.25).set_ease(Tween.EASE_OUT)
	_flinch_tween.tween_method(_tilt.bind(axis), 1.0, 0.0, flinch_time * 0.75).set_ease(Tween.EASE_IN_OUT)


func is_flinching() -> bool:
	return _flinch_tween != null and _flinch_tween.is_running()


## Length in seconds of an animation. Returns 0.0 when it does not exist.
func animation_length(anim: StringName) -> float:
	if not _animation_player.has_animation(anim):
		push_warning("CharacterModel: missing animation '%s'" % anim)
		return 0.0
	return _animation_player.get_animation(anim).length


## Seconds from the start of an attack to its follow-through (recovery_start).
## The full length when the animation has no such event.
func action_length(anim: StringName) -> float:
	var recovery: float = event_time(anim, AnimationEvents.METHOD_RECOVERY_START)
	return recovery if recovery >= 0.0 else animation_length(anim)


## Time from the first hitbox_on (x) to the last hitbox_off (y), in seconds.
## The whole action when the animation has no hitbox events.
func swing_window(anim: StringName) -> Vector2:
	var first: float = event_time(anim, AnimationEvents.METHOD_HITBOX_ON)
	var last: float = _find_event(anim, AnimationEvents.METHOD_HITBOX_OFF, true)
	return Vector2(first, last) if first >= 0.0 and last > first else Vector2(0.0, action_length(anim))


## Seconds left of the one-shot animation that plays now. 0.0 for a loop or when nothing plays.
func time_left() -> float:
	if not _animation_player.is_playing():
		return 0.0
	var clip: Animation = _animation_player.get_animation(_animation_player.current_animation)
	if clip == null or clip.loop_mode != Animation.LOOP_NONE:
		return 0.0
	return maxf(clip.length - _animation_player.current_animation_position, 0.0) / _play_speed


## Time in seconds of the first `method` event in `anim`. Returns -1.0 when there is none.
func event_time(anim: StringName, method: StringName) -> float:
	return _find_event(anim, method, false)


## Playback position in seconds of the current animation.
func current_position() -> float:
	return _animation_player.current_animation_position


func get_events() -> AnimationEvents:
	return _animation_events


## The BoneAttachment3D on the right hand. The entity puts its Hitbox here.
func get_weapon_socket() -> BoneAttachment3D:
	return _weapon_socket


## The BoneAttachment3D on the left hand. Null on models without a shield.
func get_shield_socket() -> BoneAttachment3D:
	return _shield_socket
#endregion


#region Helpers
func _tilt(amount: float, axis: Vector3) -> void:
	basis = Basis(axis, deg_to_rad(flinch_angle_deg) * amount) * _rest_basis


func _set_overlay(material: Material) -> void:
	for mesh: MeshInstance3D in _body_meshes:
		mesh.material_overlay = material


## Time in seconds of the first (or `last`) `method` event in `anim`. -1.0 when there is none.
func _find_event(anim: StringName, method: StringName, last: bool) -> float:
	if not _animation_player.has_animation(anim):
		return -1.0
	var found: float = -1.0
	var clip: Animation = _animation_player.get_animation(anim)
	for track: int in clip.get_track_count():
		if clip.track_get_type(track) != Animation.TYPE_METHOD:
			continue
		for key: int in clip.track_get_key_count(track):
			if clip.method_track_get_name(track, key) == method and (last or found < 0.0):
				found = clip.track_get_key_time(track, key)
	return found
#endregion


#region Signal Handlers
func _on_animation_player_animation_finished(anim_name: StringName) -> void:
	animation_finished.emit(anim_name)
#endregion
