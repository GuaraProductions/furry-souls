extends GutBaseTest

var _shake: CameraShake
var _rng: RandomNumberGenerator


func before_each() -> void:
	_shake = CameraShake.new()
	_shake.decay = 2.0
	_shake.max_offset = 0.5
	_rng = RandomNumberGenerator.new()
	_rng.seed = 7


func test_inactive_shake_gives_no_offset() -> void:
	assert_false(_shake.is_active())
	assert_eq(_shake.tick(0.1, _rng), Vector2.ZERO)


func test_trauma_is_capped_at_one() -> void:
	_shake.add(0.8)
	_shake.add(0.8)
	assert_eq(_shake.trauma, 1.0)


func test_offset_stays_inside_max_offset() -> void:
	_shake.add(1.0)
	for i: int in 10:
		var offset: Vector2 = _shake.tick(0.01, _rng)
		assert_lte(absf(offset.x), _shake.max_offset)
		assert_lte(absf(offset.y), _shake.max_offset)


func test_offset_moves_smoothly_between_frames() -> void:
	_shake.decay = 0.1
	_shake.add(1.0)
	var previous: Vector2 = _shake.tick(0.001, _rng)
	for i: int in 60:
		var offset: Vector2 = _shake.tick(0.001, _rng)
		assert_lt(offset.distance_to(previous), _shake.max_offset * 0.25)
		previous = offset


func test_falloff_is_full_at_center_and_zero_at_radius() -> void:
	assert_eq(CameraShake.falloff(0.0, 10.0), 1.0)
	assert_almost_eq(CameraShake.falloff(5.0, 10.0), 0.5, 0.0001)
	assert_eq(CameraShake.falloff(10.0, 10.0), 0.0)
	assert_eq(CameraShake.falloff(20.0, 10.0), 0.0)
	assert_eq(CameraShake.falloff(0.0, 0.0), 0.0)


func test_shake_decays_to_zero() -> void:
	_shake.add(1.0)
	assert_true(_shake.is_active())
	_shake.tick(0.3, _rng)
	assert_almost_eq(_shake.trauma, 0.4, 0.0001)
	_shake.tick(0.3, _rng)
	assert_false(_shake.is_active())
	assert_eq(_shake.tick(0.1, _rng), Vector2.ZERO)
