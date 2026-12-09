extends GutBaseTest

var _moveset: BossMoveset


func before_each() -> void:
	_moveset = BossMoveset.new()


func test_phase_for_health_ratio() -> void:
	assert_eq(_moveset.phase_for_ratio(1.0), 1)
	assert_eq(_moveset.phase_for_ratio(0.51), 1)
	assert_eq(_moveset.phase_for_ratio(0.5), 2)
	assert_eq(_moveset.phase_for_ratio(0.0), 2)
