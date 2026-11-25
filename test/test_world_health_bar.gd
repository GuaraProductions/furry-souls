extends GutBaseTest

const BAR_SCENE: PackedScene = preload("uid://c8w2hbar4enmy")

var _stats: CharacterStats
var _bar: WorldHealthBar


func before_each() -> void:
	_stats = CharacterStats.new()
	_stats.max_health = 60.0
	_stats.reset_health()
	_bar = BAR_SCENE.instantiate()
	_bar.stats = _stats
	add_child_autofree(_bar)


func _ratio() -> float:
	return _bar.get_instance_shader_parameter(WorldHealthBar.RATIO_PARAM)


func test_fill_ratio() -> void:
	assert_eq(WorldHealthBar.fill_ratio(30.0, 60.0), 0.5)
	assert_eq(WorldHealthBar.fill_ratio(0.0, 60.0), 0.0)
	assert_eq(WorldHealthBar.fill_ratio(90.0, 60.0), 1.0)
	assert_eq(WorldHealthBar.fill_ratio(10.0, 0.0), 0.0)


func test_should_show_only_when_hurt_and_alive() -> void:
	assert_false(WorldHealthBar.should_show(60.0, 60.0))
	assert_true(WorldHealthBar.should_show(59.0, 60.0))
	assert_false(WorldHealthBar.should_show(0.0, 60.0))


func test_hidden_at_full_health() -> void:
	assert_false(_bar.visible)
	assert_eq(_ratio(), 1.0)


func test_damage_shows_bar_and_lowers_fill() -> void:
	_stats.health = 45.0
	assert_true(_bar.visible)
	assert_almost_eq(_ratio(), 0.75, 0.001)


func test_death_hides_bar() -> void:
	_stats.health = 10.0
	_stats.health = 0.0
	assert_false(_bar.visible)


func test_reset_hides_bar() -> void:
	_stats.health = 10.0
	_stats.reset_health()
	assert_false(_bar.visible)
	assert_eq(_ratio(), 1.0)
