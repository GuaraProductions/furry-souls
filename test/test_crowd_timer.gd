extends GutBaseTest

var _timer: CrowdTimer


func before_each() -> void:
	_timer = CrowdTimer.new()
	_timer.near_distance = 1.5
	_timer.limit = 2.0
	_timer.cool_rate = 1.0
	add_child_autofree(_timer)


func test_crowded_after_the_limit_and_not_before() -> void:
	_timer.tick(1.0, 1.9)
	assert_false(_timer.is_crowded())
	_timer.tick(1.0, 0.2)
	assert_true(_timer.is_crowded())


func test_time_away_lowers_the_count() -> void:
	_timer.tick(1.0, 1.5)
	_timer.tick(3.0, 1.0)
	_timer.tick(1.0, 1.0)
	assert_false(_timer.is_crowded())


func test_reset_starts_again() -> void:
	_timer.tick(1.0, 3.0)
	_timer.reset()
	assert_false(_timer.is_crowded())
