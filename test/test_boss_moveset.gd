extends GutBaseTest

var _moveset: BossMoveset
var _a: AttackData
var _b: AttackData


func before_each() -> void:
	_a = AttackData.new()
	_b = AttackData.new()
	_moveset = BossMoveset.new()
	_moveset.phase_1 = [_a] as Array[AttackData]
	_moveset.phase_2 = [_b] as Array[AttackData]


func test_attacks_for_each_phase() -> void:
	assert_eq(_moveset.attacks_for_phase(1), [_a] as Array[AttackData])
	assert_eq(_moveset.attacks_for_phase(2), [_b] as Array[AttackData])


func test_unknown_phase_uses_the_last_phase() -> void:
	assert_eq(_moveset.attacks_for_phase(3), [_b] as Array[AttackData])


func test_phase_threshold_default_is_half() -> void:
	assert_almost_eq(_moveset.phase_threshold, 0.5, 0.001)


func test_phase_for_health_ratio() -> void:
	assert_eq(_moveset.phase_for_ratio(1.0), 1)
	assert_eq(_moveset.phase_for_ratio(0.51), 1)
	assert_eq(_moveset.phase_for_ratio(0.5), 2)
	assert_eq(_moveset.phase_for_ratio(0.0), 2)
