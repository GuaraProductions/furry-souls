extends GutBaseTest

const SCENE: PackedScene = preload("res://game/ui/victory_screen.tscn")

var _finished_count: int = 0


func _make() -> VictoryScreen:
	var screen: VictoryScreen = SCENE.instantiate() as VictoryScreen
	add_child_autofree(screen)
	_finished_count = 0
	screen.sequence_finished.connect(func() -> void: _finished_count += 1)
	return screen


func test_hidden_and_idle_at_start() -> void:
	var screen: VictoryScreen = _make()
	assert_false(screen.visible)
	assert_false(screen.is_playing())


func test_title_text_and_gold_color() -> void:
	var screen: VictoryScreen = _make()
	var title: Label = screen.get_node("%Title")
	assert_eq(title.text, "INIMIGO DERROTADO")
	assert_true(title.get_theme_color("font_color").is_equal_approx(Color("d9a441")))


func test_start_shows_and_plays() -> void:
	var screen: VictoryScreen = _make()
	screen.start()
	assert_true(screen.visible)
	assert_true(screen.is_playing())


func test_finishes_once_after_five_seconds() -> void:
	var screen: VictoryScreen = _make()
	screen.start()
	screen._process(4.5)
	assert_true(screen.is_playing())
	assert_eq(_finished_count, 0)
	screen._process(0.6)
	assert_false(screen.is_playing())
	assert_false(screen.visible)
	assert_eq(_finished_count, 1)
	screen._process(1.0)
	assert_eq(_finished_count, 1)
