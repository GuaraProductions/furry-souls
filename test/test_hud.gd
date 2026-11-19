extends GutBaseTest

const HUD_SCENE: PackedScene = preload("uid://c7qbeg0c010vw")

var _stats: CharacterStats


func _make_hud() -> Hud:
	_stats = CharacterStats.new()
	_stats.reset_health()
	_stats.reset_stamina()
	var hud: Hud = HUD_SCENE.instantiate() as Hud
	hud.player_stats = _stats
	add_child_autofree(hud)
	return hud


func test_bar_widths_follow_health_and_stamina() -> void:
	var hud: Hud = _make_hud()
	_stats.health = 50.0
	_stats.stamina = 25.0
	var health_fill: Control = hud.get_node("%HealthFill")
	var stamina_fill: Control = hud.get_node("%StaminaFill")
	assert_almost_eq(health_fill.size.x, 50.0 * hud.health_pixels_per_point, 0.01)
	assert_almost_eq(stamina_fill.size.x, 25.0 * hud.stamina_pixels_per_point, 0.01)


func test_back_width_is_proportional_to_max() -> void:
	var hud: Hud = _make_hud()
	var health_back: Control = hud.get_node("%HealthBack")
	assert_almost_eq(health_back.size.x, _stats.max_health * hud.health_pixels_per_point, 0.01)
	_stats.max_health = 200.0
	_stats.health = 200.0
	assert_almost_eq(health_back.size.x, 600.0, 0.01)


func test_flask_label_shows_charges() -> void:
	var hud: Hud = _make_hud()
	var label: Label = hud.get_node("%FlaskCount")
	var icon: Control = hud.get_node("%FlaskIcon")
	assert_eq(label.text, "3")
	assert_eq(icon.modulate.a, 1.0)
	_stats.flask_charges = 0
	assert_eq(label.text, "0")
	assert_lt(icon.modulate.a, 1.0)


func test_damage_chunk_stays_then_shrinks() -> void:
	var hud: Hud = _make_hud()
	var loss: Control = hud.get_node("%HealthLoss")
	var fill: Control = hud.get_node("%HealthFill")
	_stats.health = 60.0
	assert_almost_eq(loss.size.x, 100.0 * hud.health_pixels_per_point, 0.01)
	assert_almost_eq(fill.size.x, 60.0 * hud.health_pixels_per_point, 0.01)
	assert_true(hud.is_processing())
	hud._process(0.5)
	assert_almost_eq(loss.size.x, 100.0 * hud.health_pixels_per_point, 0.01)
	hud._process(0.2)
	hud._process(0.1)
	assert_lt(loss.size.x, 100.0 * hud.health_pixels_per_point)
	hud._process(10.0)
	assert_almost_eq(loss.size.x, fill.size.x, 0.01)
	assert_false(hud.is_processing())


func test_process_is_off_by_default() -> void:
	var hud: Hud = _make_hud()
	assert_false(hud.is_processing())
	assert_false((hud.get_node("%LockMarker") as Control).visible)


func test_lock_target_null_hides_marker() -> void:
	var hud: Hud = _make_hud()
	var target: Node3D = Node3D.new()
	add_child_autofree(target)
	hud.set_lock_target(target)
	assert_true(hud.is_processing())
	hud.set_lock_target(null)
	assert_false((hud.get_node("%LockMarker") as Control).visible)
	assert_false(hud.is_processing())
