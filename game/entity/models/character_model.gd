class_name CharacterModel
extends Node3D
## Animated character model. The entity calls play() and listens to the
## AnimationEvents signals (get_events()). The model scene holds the imported
## mesh, the AnimationPlayer, the AnimationEvents node and the weapon sockets.

## Emitted when a non-looping animation reaches its end.
signal animation_finished(anim: StringName)

const DEFAULT_BLEND: float = 0.1

@onready var _animation_player: AnimationPlayer = %AnimationPlayer
@onready var _animation_events: AnimationEvents = %AnimationEvents


func _ready() -> void:
	_animation_player.animation_finished.connect(_on_animation_player_animation_finished)


## Play an animation. A one-shot animation restarts when it is asked again.
func play(anim: StringName, blend: float = DEFAULT_BLEND) -> void:
	if not _animation_player.has_animation(anim):
		push_warning("CharacterModel: missing animation '%s'" % anim)
		return
	var clip: Animation = _animation_player.get_animation(anim)
	var restart: bool = clip.loop_mode == Animation.LOOP_NONE \
			and _animation_player.assigned_animation == anim
	_animation_player.play(anim, blend)
	if restart:
		_animation_player.seek(0.0, true)


## Length in seconds of an animation. Returns 0.0 when it does not exist.
func animation_length(anim: StringName) -> float:
	if not _animation_player.has_animation(anim):
		push_warning("CharacterModel: missing animation '%s'" % anim)
		return 0.0
	return _animation_player.get_animation(anim).length


## Playback position in seconds of the current animation.
func current_position() -> float:
	return _animation_player.current_animation_position


func get_events() -> AnimationEvents:
	return _animation_events


## The BoneAttachment3D on the right hand. The entity puts its Hitbox here.
func get_weapon_socket() -> BoneAttachment3D:
	return get_node_or_null(^"%WeaponSocket") as BoneAttachment3D


## The BoneAttachment3D on the left hand. Null on models without a shield.
func get_shield_socket() -> BoneAttachment3D:
	return get_node_or_null(^"%ShieldSocket") as BoneAttachment3D


func _on_animation_player_animation_finished(anim_name: StringName) -> void:
	animation_finished.emit(anim_name)
