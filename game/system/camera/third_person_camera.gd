class_name ThirdPersonCamera
extends Node3D
## Third-person orbit camera. Free mode follows the mouse. Lock mode looks at a target.

#region Exports
@export var follow: Node3D:
	set(value):
		follow = value
		set_physics_process(follow != null)

@export_group("Look")
@export_range(0.0005, 0.02, 0.0005) var mouse_sensitivity: float = 0.003
@export_range(-89.0, 0.0, 1.0) var pitch_min_deg: float = -60.0
@export_range(0.0, 89.0, 1.0) var pitch_max_deg: float = 40.0
@export_range(0.5, 30.0, 0.5) var lock_turn_speed: float = 8.0

@export_group("Rig")
@export_range(1.0, 8.0, 0.1) var arm_length: float = 3.5
@export_range(0.0, 3.0, 0.05) var pivot_height: float = 1.5

@export_group("Shake")
## Shake trauma lost per second (1.0 = a full shake lasts one second).
@export_range(0.1, 10.0, 0.1) var shake_decay: float = 1.5
## Camera offset in meters at full shake.
@export_range(0.0, 2.0, 0.01) var shake_max_offset: float = 0.25
## Shake speed. Higher values shake faster. Low values sway.
@export_range(1.0, 60.0, 0.5) var shake_frequency: float = 15.0
#endregion

#region State
var yaw: float = 0.0
var pitch: float = -0.2

var _lock_target: Node3D
var _base_v_offset: float = 0.0
var _shake: CameraShake = CameraShake.new()
var _shake_rng: RandomNumberGenerator = RandomNumberGenerator.new()

@onready var _spring_arm: SpringArm3D = %SpringArm3D
@onready var _camera: Camera3D = %Camera3D
#endregion


#region Lifecycle
func _ready() -> void:
	set_process(false)
	set_physics_process(follow != null)
	if _spring_arm == null or _camera == null:
		push_warning("ThirdPersonCamera: SpringArm3D or Camera3D is missing.")
		return
	_spring_arm.spring_length = arm_length
	_shake.decay = shake_decay
	_shake.max_offset = shake_max_offset
	_shake.frequency = shake_frequency
	_shake_rng.randomize()
	_apply_rotation()


func _unhandled_input(event: InputEvent) -> void:
	if _lock_target != null:
		return
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion == null:
		return
	yaw -= motion.relative.x * mouse_sensitivity
	pitch -= motion.relative.y * mouse_sensitivity
	_clamp_pitch()
	_apply_rotation()


func _physics_process(delta: float) -> void:
	if follow == null:
		return
	global_position = follow.global_position + Vector3(0.0, pivot_height, 0.0)
	if _lock_target != null:
		if is_instance_valid(_lock_target):
			_turn_toward(_lock_target.global_position + Vector3(0,-3,0), delta)
		else:
			_lock_target = null
	_apply_rotation()


# Visual only: runs while a shake is active (see `shake`).
func _process(delta: float) -> void:
	var offset: Vector2 = _shake.tick(delta, _shake_rng)
	_camera.h_offset = offset.x
	_camera.v_offset = _base_v_offset + offset.y
	if not _shake.is_active():
		_camera.h_offset = 0.0
		_camera.v_offset = _base_v_offset
		set_process(false)
#endregion


#region Public API
## A target locks the view on it. `null` gives back free mode.
func set_lock_target(target: Node3D) -> void:
	_lock_target = target
	_base_v_offset = 0.3 if _lock_target else 0.0
	_camera.v_offset = _base_v_offset


## Shakes the view. `amount` adds trauma (0..1); the shake fades by itself.
func shake(amount: float) -> void:
	_shake.add(amount)
	set_process(_shake.is_active())


## Shakes the view for an impact at `origin`. The shake is `amount` at the
## followed node and fades to 0 at `radius` meters.
func shake_at(origin: Vector3, amount: float, radius: float) -> void:
	var center: Vector3 = follow.global_position if follow != null else global_position
	var scale_factor: float = CameraShake.falloff(center.distance_to(origin), radius)
	if scale_factor > 0.0:
		shake(amount * scale_factor)


func get_camera() -> Camera3D:
	return _camera


## Horizontal unit vector that points where the camera looks.
func flat_forward() -> Vector3:
	return Vector3(-sin(yaw), 0.0, -cos(yaw))


## Horizontal unit vector that points to the right of the camera.
func flat_right() -> Vector3:
	return Vector3(cos(yaw), 0.0, -sin(yaw))
#endregion


#region Helpers
func _turn_toward(point: Vector3, delta: float) -> void:
	var to_point: Vector3 = point - global_position
	var length: float = to_point.length()
	if length < 0.001:
		return
	var target_yaw: float = atan2(-to_point.x, -to_point.z)
	var target_pitch: float = asin(clampf(to_point.y / length, -1.0, 1.0))
	var weight: float = 1.0 - exp(-lock_turn_speed * delta)
	yaw = lerp_angle(yaw, target_yaw, weight)
	pitch = lerpf(pitch, target_pitch, weight)
	_clamp_pitch()


func _clamp_pitch() -> void:
	pitch = clampf(pitch, deg_to_rad(pitch_min_deg), deg_to_rad(pitch_max_deg))


func _apply_rotation() -> void:
	rotation = Vector3(pitch, yaw, 0.0)
#endregion
