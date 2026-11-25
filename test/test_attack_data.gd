extends GutBaseTest


func test_min_reach_default_is_zero() -> void:
	assert_almost_eq(AttackData.new().min_reach, 0.0, 0.001)


func test_posture_amount_defaults_to_damage() -> void:
	var a: AttackData = AttackData.new()
	a.damage = 40.0
	assert_almost_eq(a.posture_amount(), 40.0, 0.001)


func test_posture_amount_uses_posture_damage_when_set() -> void:
	var a: AttackData = AttackData.new()
	a.damage = 40.0
	a.posture_damage = 10.0
	assert_almost_eq(a.posture_amount(), 10.0, 0.001)


func test_in_range() -> void:
	var a: AttackData = AttackData.new()
	a.min_reach = 4.0
	a.reach = 8.0
	assert_false(a.in_range(3.0))
	assert_true(a.in_range(4.0))
	assert_true(a.in_range(8.0))
	assert_false(a.in_range(8.5))
