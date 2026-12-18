extends GutBaseTest

const CAMERA_UID: String = "uid://cd8o4b0vo71jf"

var _cam: ThirdPersonCamera
var _follow: Node3D


func before_each() -> void:
	_cam = (load(CAMERA_UID) as PackedScene).instantiate() as ThirdPersonCamera
	_follow = Node3D.new()
	add_child_autofree(_follow)
	add_child_autofree(_cam)
	_cam.follow = _follow


func test_flat_vectors_are_horizontal_and_unit() -> void:
	_cam.yaw = 0.7
	assert_almost_eq(_cam.flat_forward().y, 0.0, 0.0001)
	assert_almost_eq(_cam.flat_forward().length(), 1.0, 0.0001)
	assert_almost_eq(_cam.flat_right().length(), 1.0, 0.0001)
	assert_almost_eq(_cam.flat_forward().dot(_cam.flat_right()), 0.0, 0.0001)


func test_lock_turns_toward_target() -> void:
	var target: Node3D = Node3D.new()
	add_child_autofree(target)
	target.global_position = Vector3(10, 1.5, 0)
	_cam.set_lock_target(target)
	for i: int in 120:
		_cam._physics_process(1.0 / 60.0)
	assert_gt(_cam.flat_forward().dot(Vector3.RIGHT), 0.99)
	_cam.set_lock_target(null)
	var before: float = _cam.yaw
	_cam._physics_process(1.0 / 60.0)
	assert_eq(_cam.yaw, before)


func test_shake_at_inside_radius_shakes_less_with_distance() -> void:
	_cam.shake_at(Vector3(5.0, 0.0, 0.0), 1.0, 10.0)
	assert_true(_cam.is_processing())
	assert_almost_eq(_cam._shake.trauma, 0.5, 0.0001)


func test_shake_at_outside_radius_does_not_shake() -> void:
	_cam.shake_at(Vector3(11.0, 0.0, 0.0), 1.0, 10.0)
	assert_false(_cam.is_processing())


func test_shake_runs_until_it_decays_then_restores_the_offset() -> void:
	var camera: Camera3D = _cam.get_camera()
	_cam.shake(1.0)
	assert_true(_cam.is_processing())
	_cam._process(0.05)
	assert_ne(Vector2(camera.h_offset, camera.v_offset), Vector2.ZERO)
	for i: int in 200:
		_cam._process(0.05)
	assert_false(_cam.is_processing())
	assert_eq(camera.h_offset, 0.0)
	assert_eq(camera.v_offset, 0.0)
