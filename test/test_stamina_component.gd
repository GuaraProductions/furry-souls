extends GutBaseTest

var _stats: CharacterStats
var _area: AreaState
var _comp: StaminaComponent
var _exhausted_count: int = 0


func before_each() -> void:
	_stats = CharacterStats.new()
	_area = AreaState.new()
	_comp = StaminaComponent.new()
	_comp.stats = _stats
	_comp.area_state = _area
	add_child_autofree(_comp)
	_exhausted_count = 0
	_comp.exhausted.connect(func() -> void: _exhausted_count += 1)


func test_ready_fills_stamina() -> void:
	assert_eq(_stats.stamina, _stats.max_stamina)


func test_can_act_with_low_stamina() -> void:
	_stats.stamina = 0.1
	assert_true(_comp.can_act())
	_comp.spend(20.0)
	assert_eq(_stats.stamina, 0.0)


func test_cannot_act_at_zero() -> void:
	_stats.stamina = 0.0
	assert_false(_comp.can_act())


func test_no_regen_before_delay() -> void:
	_comp.spend(50.0)
	_comp.tick(_stats.stamina_regen_delay - 0.1)
	assert_eq(_stats.stamina, 50.0)


func test_regen_after_delay() -> void:
	_comp.spend(50.0)
	_comp.tick(_stats.stamina_regen_delay)
	_comp.tick(1.0)
	assert_almost_eq(_stats.stamina, 50.0 + _stats.stamina_regen_rate, 0.01)


func test_regen_multiplier_half() -> void:
	_comp.regen_multiplier = 0.5
	_comp.spend(50.0)
	_comp.tick(_stats.stamina_regen_delay)
	_comp.tick(1.0)
	assert_almost_eq(_stats.stamina, 50.0 + _stats.stamina_regen_rate * 0.5, 0.01)


func test_spend_resets_delay() -> void:
	_comp.spend(50.0)
	_comp.tick(_stats.stamina_regen_delay)
	_comp.spend(10.0)
	_comp.tick(_stats.stamina_regen_delay - 0.1)
	assert_eq(_stats.stamina, 40.0)


func test_drain_is_continuous_and_resets_delay() -> void:
	_comp.drain(12.0, 0.5)
	assert_almost_eq(_stats.stamina, 94.0, 0.001)
	_comp.tick(_stats.stamina_regen_delay - 0.1)
	assert_almost_eq(_stats.stamina, 94.0, 0.001)


func test_exhausted_emits_once_per_drop() -> void:
	_comp.spend(100.0)
	_comp.spend(10.0)
	assert_eq(_exhausted_count, 1)
	_stats.stamina = 50.0
	_comp.spend(60.0)
	assert_eq(_exhausted_count, 2)


func test_reset_by_area_signal() -> void:
	_comp.spend(80.0)
	_area.request_reset()
	assert_eq(_stats.stamina, _stats.max_stamina)


func test_infinite_stamina_is_not_spent() -> void:
	_comp.infinite = true
	_comp.spend(80.0)
	assert_eq(_stats.stamina, _stats.max_stamina)
	assert_eq(_exhausted_count, 0)
	_comp.infinite = false
	_comp.spend(80.0)
	assert_eq(_stats.stamina, _stats.max_stamina - 80.0)
