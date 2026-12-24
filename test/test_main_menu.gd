extends GutBaseTest
## The title screen: the default selection and one request per choice.

const MENU_SCENE_UID: String = "uid://oa1t7v33p1qy"

var _mouse_mode: Input.MouseMode


func before_each() -> void:
	_mouse_mode = Input.mouse_mode


func after_each() -> void:
	get_tree().paused = false
	Input.mouse_mode = _mouse_mode


func _make() -> MainMenu:
	var menu := (load(MENU_SCENE_UID) as PackedScene).instantiate() as MainMenu
	add_child_autofree(menu)
	watch_signals(menu)
	return menu


func _item(menu: MainMenu, item_name: String) -> MenuItem:
	return menu.get_node("%" + item_name) as MenuItem


func test_play_has_the_focus_at_open() -> void:
	var menu := _make()

	assert_true(_item(menu, "Play").has_focus())


func test_mouse_motion_moves_the_selection() -> void:
	var menu := _make()

	_item(menu, "Quit").gui_input.emit(InputEventMouseMotion.new())

	assert_true(_item(menu, "Quit").has_focus())


func test_a_double_confirm_requests_play_once() -> void:
	var menu := _make()

	_item(menu, "Play").pressed.emit()
	_item(menu, "Play").pressed.emit()

	assert_signal_emit_count(menu, "play_requested", 1)


func test_quit_only_requests_to_quit() -> void:
	var menu := _make()

	_item(menu, "Quit").pressed.emit()

	assert_signal_emit_count(menu, "quit_requested", 1)
	assert_signal_not_emitted(menu, "play_requested")


func test_an_arrow_takes_the_lost_focus_back() -> void:
	var menu := _make()
	_item(menu, "Play").release_focus()
	var event := InputEventAction.new()
	event.action = &"ui_down"
	event.pressed = true

	menu._unhandled_input(event)

	assert_true(_item(menu, "Play").has_focus())
