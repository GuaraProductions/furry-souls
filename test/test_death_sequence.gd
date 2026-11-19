extends GutBaseTest

const Phase = DeathSequence.Phase

var _seq: DeathSequence
var _phases: Array[int] = []
var _reset_count: int = 0
var _finished_count: int = 0


func before_each() -> void:
	_seq = DeathSequence.new()
	_phases.clear()
	_reset_count = 0
	_finished_count = 0
	_seq.phase_changed.connect(func(p: Phase) -> void: _phases.append(p))
	_seq.reset_point_reached.connect(func() -> void: _reset_count += 1)
	_seq.sequence_finished.connect(func() -> void: _finished_count += 1)


func test_default_total_is_nine_seconds() -> void:
	assert_eq(_seq.total_time(), 9.0)


func test_start_enters_dying() -> void:
	_seq.start()
	assert_eq(_seq.phase, Phase.DYING)
	assert_true(_seq.is_running())


func test_phase_boundaries() -> void:
	_seq.start()
	var expected: Array = [
		[1.9, Phase.DYING], [0.1, Phase.GRAYSCALE], [1.0, Phase.TEXT_IN],
		[1.0, Phase.HOLD], [3.0, Phase.FADE_OUT], [1.0, Phase.RESPAWN],
	]
	for step: Array in expected:
		_seq.advance(step[0])
		assert_eq(_seq.phase, step[1])


func test_reset_point_once_at_eight_seconds() -> void:
	_seq.start()
	_seq.advance(7.9)
	assert_eq(_reset_count, 0)
	_seq.advance(0.1)
	assert_eq(_reset_count, 1)
	_seq.advance(0.5)
	assert_eq(_reset_count, 1)
	assert_eq(_seq.phase, Phase.RESPAWN)


func test_finished_once_at_nine_seconds() -> void:
	_seq.start()
	_seq.advance(8.9)
	assert_eq(_finished_count, 0)
	_seq.advance(0.1)
	assert_eq(_finished_count, 1)
	_seq.advance(5.0)
	assert_eq(_finished_count, 1)
	assert_eq(_seq.phase, Phase.DONE)
	assert_false(_seq.is_running())


func test_large_delta_crosses_all_phases_in_order() -> void:
	_seq.start()
	_seq.advance(100.0)
	assert_eq(_phases, [
		Phase.DYING, Phase.GRAYSCALE, Phase.TEXT_IN, Phase.HOLD,
		Phase.FADE_OUT, Phase.RESPAWN, Phase.DONE,
	])
	assert_eq(_reset_count, 1)
	assert_eq(_finished_count, 1)


func test_large_delta_stops_in_the_right_phase() -> void:
	_seq.start()
	_seq.advance(4.5)
	assert_eq(_seq.phase, Phase.HOLD)
	assert_almost_eq(_seq.phase_progress(), 0.5 / 3.0, 0.001)


func test_progress_inside_phase() -> void:
	_seq.start()
	_seq.advance(1.0)
	assert_almost_eq(_seq.phase_progress(), 0.5, 0.001)


func test_start_restarts() -> void:
	_seq.start()
	_seq.advance(5.0)
	_seq.start()
	assert_eq(_seq.phase, Phase.DYING)
	assert_almost_eq(_seq.phase_progress(), 0.0, 0.001)
	_seq.advance(100.0)
	assert_eq(_reset_count, 1)
	assert_eq(_finished_count, 1)


func test_advance_does_nothing_before_start() -> void:
	_seq.advance(20.0)
	assert_eq(_phases.size(), 0)
	assert_eq(_finished_count, 0)


func test_custom_times_move_reset_point() -> void:
	_seq.set_duration(Phase.DYING, 1.0)
	_seq.start()
	_seq.advance(6.9)
	assert_eq(_reset_count, 0)
	_seq.advance(0.1)
	assert_eq(_reset_count, 1)
