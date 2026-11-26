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


func test_bar_values_follow_health_and_stamina() -> void:
	var hud: Hud = _make_hud()
	_stats.health = 50.0
	_stats.stamina = 25.0
	var health_fill: TextureProgressBar = hud.get_node("%HealthFill")
	var stamina_fill: TextureProgressBar = hud.get_node("%StaminaFill")
	assert_almost_eq(health_fill.value, 50.0, 0.01)
	assert_almost_eq(stamina_fill.value, 25.0, 0.01)


func test_bars_keep_fractional_values() -> void:
	var hud: Hud = _make_hud()
	_stats.health = 50.123
	_stats.stamina = 25.123
	assert_almost_eq((hud.get_node("%HealthFill") as TextureProgressBar).value, 50.123, 0.0005)
	assert_almost_eq((hud.get_node("%StaminaFill") as TextureProgressBar).value, 25.123, 0.0005)


func test_back_width_is_proportional_to_max() -> void:
	var hud: Hud = _make_hud()
	var health_back: Control = hud.get_node("%HealthBack")
	assert_almost_eq(health_back.size.x, _stats.max_health * hud.health_pixels_per_point, 0.01)
	_stats.max_health = 200.0
	_stats.health = 200.0
	assert_almost_eq(health_back.size.x, 600.0, 0.01)
	assert_eq((hud.get_node("%HealthFill") as TextureProgressBar).max_value, 200.0)
	assert_eq((hud.get_node("%HealthLoss") as TextureProgressBar).max_value, 200.0)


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
	var loss: TextureProgressBar = hud.get_node("%HealthLoss")
	var fill: TextureProgressBar = hud.get_node("%HealthFill")
	_stats.health = 60.0
	assert_almost_eq(loss.value, 100.0, 0.01)
	assert_almost_eq(fill.value, 60.0, 0.01)
	assert_true(hud.is_processing())
	hud._process(0.5)
	assert_almost_eq(loss.value, 100.0, 0.01)
	hud._process(0.2)
	hud._process(0.1)
	assert_lt(loss.value, 100.0)
	hud._process(10.0)
	assert_almost_eq(loss.value, fill.value, 0.01)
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


func _make_boss_hud() -> Array:
	var hud: Hud = _make_hud()
	var encounter: BossEncounter = BossEncounter.new()
	encounter.boss_name = "Test Boss"
	var boss_stats: CharacterStats = CharacterStats.new()
	boss_stats.reset_health()
	hud.bind_boss(encounter, boss_stats)
	return [hud, encounter, boss_stats]


func test_boss_bar_hidden_at_start() -> void:
	var parts: Array = _make_boss_hud()
	assert_false((parts[0] as Hud).get_node("%BossBar").visible)


func test_boss_bar_shows_on_started_with_name() -> void:
	var parts: Array = _make_boss_hud()
	(parts[1] as BossEncounter).start()
	assert_true((parts[0] as Hud).get_node("%BossBar").visible)
	assert_eq((parts[0] as Hud).get_node("%BossName").text, "Test Boss")


func test_boss_bar_hides_on_defeated_and_reset_done() -> void:
	var parts: Array = _make_boss_hud()
	var encounter: BossEncounter = parts[1]
	var bar: Control = (parts[0] as Hud).get_node("%BossBar")
	encounter.start()
	encounter.defeat()
	assert_false(bar.visible)
	encounter.status = BossEncounter.Status.INACTIVE
	encounter.start()
	assert_true(bar.visible)
	encounter.reset()
	assert_false(bar.visible)


func test_boss_bar_follows_health_only_while_visible() -> void:
	var parts: Array = _make_boss_hud()
	var boss_stats: CharacterStats = parts[2]
	var fill: TextureProgressBar = (parts[0] as Hud).get_node("%BossFill")
	(parts[1] as BossEncounter).start()
	boss_stats.health = 40.0
	assert_almost_eq(fill.value, 40.0, 0.01)
	(parts[1] as BossEncounter).defeat()
	boss_stats.health = 10.0
	assert_almost_eq(fill.value, 40.0, 0.01)


func test_bind_boss_null_is_safe() -> void:
	var parts: Array = _make_boss_hud()
	var hud: Hud = parts[0]
	(parts[1] as BossEncounter).start()
	hud.bind_boss(null, null)
	assert_false(hud.get_node("%BossBar").visible)
	hud.bind_boss(null, null)
