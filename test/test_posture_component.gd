extends GutBaseTest

var _moveset: BossMoveset
var _comp: PostureComponent
var _broken_count: int = 0


func before_each() -> void:
	_moveset = BossMoveset.new()
	_comp = PostureComponent.new()
	_comp.moveset = _moveset
	add_child_autofree(_comp)
	_broken_count = 0
	_comp.broken.connect(func() -> void: _broken_count += 1)


func test_add_sums() -> void:
	_comp.add(10.0)
	_comp.add(15.0)
	assert_eq(_comp.posture, 25.0)
	assert_almost_eq(_comp.ratio(), 25.0 / _moveset.max_posture, 0.0001)


func test_break_emits_once_and_resets() -> void:
	_comp.add(_moveset.max_posture)
	assert_eq(_broken_count, 1)
	assert_eq(_comp.posture, 0.0)
	_comp.add(1.0)
	assert_eq(_broken_count, 1)


func test_no_decay_before_delay() -> void:
	_comp.add(50.0)
	_comp.tick(_moveset.posture_decay_delay - 0.1)
	assert_eq(_comp.posture, 50.0)


func test_decay_after_delay() -> void:
	_comp.add(50.0)
	_comp.tick(_moveset.posture_decay_delay)
	_comp.tick(1.0)
	assert_almost_eq(_comp.posture, 50.0 - _moveset.posture_decay_rate, 0.001)


func test_add_restarts_delay() -> void:
	_comp.add(50.0)
	_comp.tick(_moveset.posture_decay_delay)
	_comp.add(10.0)
	_comp.tick(_moveset.posture_decay_delay - 0.1)
	assert_eq(_comp.posture, 60.0)


func test_never_negative() -> void:
	_comp.add(5.0)
	_comp.tick(_moveset.posture_decay_delay)
	_comp.tick(100.0)
	assert_eq(_comp.posture, 0.0)


func test_reset() -> void:
	_comp.add(50.0)
	_comp.reset()
	assert_eq(_comp.posture, 0.0)
	_comp.add(10.0)
	_comp.tick(_moveset.posture_decay_delay - 0.1)
	assert_eq(_comp.posture, 10.0)


func test_null_moveset_does_not_crash() -> void:
	var comp: PostureComponent = PostureComponent.new()
	add_child_autofree(comp)
	comp.add(10.0)
	comp.tick(1.0)
	comp.reset()
	assert_eq(comp.posture, 0.0)
	assert_eq(comp.ratio(), 0.0)
