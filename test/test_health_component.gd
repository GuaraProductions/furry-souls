extends GutBaseTest

var _stats: CharacterStats
var _area: AreaState
var _comp: HealthComponent
var _died_count: int = 0
var _restored_count: int = 0
var _damaged_total: float = 0.0


func before_each() -> void:
	_stats = CharacterStats.new()
	_area = AreaState.new()
	_comp = HealthComponent.new()
	_comp.stats = _stats
	_comp.area_state = _area
	add_child_autofree(_comp)
	_died_count = 0
	_restored_count = 0
	_damaged_total = 0.0
	_comp.died.connect(func() -> void: _died_count += 1)
	_comp.restored.connect(func() -> void: _restored_count += 1)
	_comp.damaged.connect(func(amount: float) -> void: _damaged_total += amount)


func test_ready_fills_health_and_flasks() -> void:
	assert_eq(_stats.health, _stats.max_health)
	assert_eq(_stats.flask_charges, _stats.flask_max)


func test_take_damage() -> void:
	_comp.take_damage(30.0)
	assert_eq(_stats.health, 70.0)
	assert_eq(_damaged_total, 30.0)
	assert_eq(_died_count, 0)


func test_died_once() -> void:
	_comp.take_damage(500.0)
	_comp.take_damage(10.0)
	assert_eq(_stats.health, 0.0)
	assert_eq(_died_count, 1)
	assert_eq(_damaged_total, 500.0)


func test_heal_clamps_to_max() -> void:
	_comp.take_damage(10.0)
	_comp.heal(50.0)
	assert_eq(_stats.health, _stats.max_health)


func test_heal_does_nothing_when_dead() -> void:
	_comp.take_damage(500.0)
	_comp.heal(50.0)
	assert_eq(_stats.health, 0.0)


func test_flask_charges() -> void:
	_comp.take_damage(50.0)
	for i: int in _stats.flask_max:
		assert_true(_comp.use_flask())
	assert_eq(_stats.flask_charges, 0)
	assert_false(_comp.use_flask())


func test_no_flask_use_at_full_health() -> void:
	assert_false(_comp.use_flask())
	assert_eq(_stats.flask_charges, _stats.flask_max)


func test_flask_does_not_heal() -> void:
	_comp.take_damage(50.0)
	_comp.use_flask()
	assert_eq(_stats.health, 50.0)


func test_reset_by_area_signal() -> void:
	_comp.take_damage(500.0)
	_comp.use_flask()
	_area.request_reset()
	assert_eq(_stats.health, _stats.max_health)
	assert_eq(_stats.flask_charges, _stats.flask_max)
	assert_eq(_restored_count, 1)
	_comp.take_damage(500.0)
	assert_eq(_died_count, 2)


func test_invulnerable_ignores_damage() -> void:
	_comp.invulnerable = true
	_comp.take_damage(30.0)
	assert_eq(_stats.health, _stats.max_health)
	assert_eq(_damaged_total, 0.0)
	_comp.invulnerable = false
	_comp.take_damage(30.0)
	assert_eq(_stats.health, 70.0)
