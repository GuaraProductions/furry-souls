extends GutBaseTest

var _area: AreaState
var _point: RespawnPoint
var _body: CharacterBody3D


func before_each() -> void:
	_area = AreaState.new()
	_point = RespawnPoint.new()
	_point.area_state = _area
	_body = CharacterBody3D.new()
	_point.target = _body
	add_child_autofree(_point)
	add_child_autofree(_body)
	_point.global_position = Vector3(1.0, 0.0, 8.0)
	_body.global_position = Vector3(20.0, 5.0, -3.0)
	_body.velocity = Vector3(4.0, -2.0, 1.0)


func test_request_reset_places_target() -> void:
	_area.request_reset()
	assert_eq(_body.global_position, Vector3(1.0, 0.0, 8.0))
	assert_eq(_body.velocity, Vector3.ZERO)


func test_null_target_does_not_crash() -> void:
	_point.target = null
	_area.request_reset()
	_point.place_target()
	assert_null(_point.target)


func test_place_target_without_area() -> void:
	var point: RespawnPoint = RespawnPoint.new()
	point.target = _body
	add_child_autofree(point)
	point.global_position = Vector3(2.0, 0.0, 2.0)
	point.place_target()
	assert_eq(_body.global_position, Vector3(2.0, 0.0, 2.0))
	assert_eq(_body.velocity, Vector3.ZERO)
