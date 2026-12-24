extends GutBaseTest
## The pause screen: it pauses the tree, and it never leaves the pause behind.

const MENU_SCENE_UID: String = "uid://oxiqxcl8m40c"

var _mouse_mode: Input.MouseMode


func before_each() -> void:
	_mouse_mode = Input.mouse_mode


func after_each() -> void:
	get_tree().paused = false
	Input.mouse_mode = _mouse_mode


func _make() -> PauseMenu:
	var menu := (load(MENU_SCENE_UID) as PackedScene).instantiate() as PauseMenu
	add_child_autofree(menu)
	watch_signals(menu)
	return menu


func _item(menu: PauseMenu, item_name: String) -> MenuItem:
	return menu.get_node("%" + item_name) as MenuItem


func _press(menu: PauseMenu, action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	menu._unhandled_input(event)


func test_open_pauses_the_tree_and_selects_continue() -> void:
	var menu := _make()

	menu.open()

	assert_true(menu.is_open())
	assert_true(menu.visible)
	assert_true(get_tree().paused)
	assert_true(_item(menu, "Continue").has_focus())


func test_continue_closes_and_unpauses() -> void:
	var menu := _make()
	menu.open()

	_item(menu, "Continue").pressed.emit()

	assert_false(menu.is_open())
	assert_false(menu.visible)
	assert_false(get_tree().paused)
	assert_signal_not_emitted(menu, "restart_requested")
	assert_signal_not_emitted(menu, "quit_to_menu_requested")


func test_the_pause_action_closes_an_open_menu() -> void:
	var menu := _make()
	menu.open()

	_press(menu, menu.controls.pause)

	assert_false(menu.is_open())
	assert_false(get_tree().paused)


func test_the_pause_action_does_not_open_a_closed_menu() -> void:
	var menu := _make()

	_press(menu, menu.controls.pause)

	assert_false(menu.is_open())
	assert_false(get_tree().paused)


func test_restart_unpauses_before_it_emits_once() -> void:
	var menu := _make()
	var paused_at_emit: Array[bool] = []
	menu.restart_requested.connect(func() -> void: paused_at_emit.append(get_tree().paused))
	menu.open()

	_item(menu, "Restart").pressed.emit()
	_item(menu, "Restart").pressed.emit()

	assert_eq(paused_at_emit, [false])
	assert_false(menu.is_open())


func test_quit_unpauses_before_it_emits_once() -> void:
	var menu := _make()
	var paused_at_emit: Array[bool] = []
	menu.quit_to_menu_requested.connect(
			func() -> void: paused_at_emit.append(get_tree().paused))
	menu.open()

	_item(menu, "Quit").pressed.emit()
	_item(menu, "Quit").pressed.emit()

	assert_eq(paused_at_emit, [false])
	assert_false(menu.is_open())


func test_an_arrow_takes_the_lost_focus_back() -> void:
	var menu := _make()
	menu.open()
	_item(menu, "Continue").release_focus()

	_press(menu, &"ui_up")

	assert_true(_item(menu, "Continue").has_focus())


func test_leaving_the_tree_while_open_unpauses() -> void:
	var menu := _make()
	menu.open()

	remove_child(menu)

	assert_false(get_tree().paused)
