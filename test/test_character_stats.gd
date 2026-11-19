extends GutBaseTest

var _stats: CharacterStats


func before_each() -> void:
	_stats = CharacterStats.new()


func test_reset_health_sets_maximums() -> void:
	_stats.reset_health()
	assert_eq(_stats.health, _stats.max_health)
	assert_eq(_stats.flask_charges, _stats.flask_max)


func test_reset_stamina_sets_maximum() -> void:
	_stats.reset_stamina()
	assert_eq(_stats.stamina, _stats.max_stamina)


func test_values_are_clamped() -> void:
	_stats.health = -10.0
	_stats.stamina = 9999.0
	_stats.flask_charges = 99
	assert_eq(_stats.health, 0.0)
	assert_eq(_stats.stamina, _stats.max_stamina)
	assert_eq(_stats.flask_charges, _stats.flask_max)


func test_change_emits_changed() -> void:
	watch_signals(_stats)
	_stats.health = 50.0
	assert_signal_emitted(_stats, "changed")


func test_is_dead() -> void:
	_stats.reset_health()
	assert_false(_stats.is_dead())
	_stats.health = 0.0
	assert_true(_stats.is_dead())
