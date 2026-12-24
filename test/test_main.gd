extends GutBaseTest
## E2E: the menu flow from the title screen to the area and back.

const MAIN_SCENE: String = "uid://be1f15kqh04gp"

var _main: Main


func before_each() -> void:
	_main = (load(MAIN_SCENE) as PackedScene).instantiate() as Main
	add_child_autofree(_main)
	await wait_process_frames(2)


func after_each() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _title() -> MainMenu:
	for child: Node in _main.get_children():
		if child is MainMenu and not child.is_queued_for_deletion():
			return child as MainMenu
	return null


func _pause_menu() -> PauseMenu:
	return _main.get_node("%PauseMenu") as PauseMenu


func _play() -> void:
	(_title().get_node("%Play") as BaseButton).pressed.emit()
	await wait_process_frames(2)


func _press_pause() -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = _main.controls.pause
	event.pressed = true
	get_viewport().push_input(event)


func _choose(item: String) -> void:
	(_pause_menu().get_node(item) as BaseButton).pressed.emit()
	await wait_process_frames(2)


func test_starts_on_the_title_without_a_level() -> void:
	assert_not_null(_title())
	assert_null(_main.level)
	_press_pause()
	assert_false(_pause_menu().is_open())


func test_play_opens_the_area_at_the_bonfire() -> void:
	await _play()
	assert_null(_title())
	var player: Player = _main.level.get_node("%Player") as Player
	var bonfire: Bonfire = _main.level.get_node("%Bonfire") as Bonfire
	assert_lt(player.global_position.distance_to(bonfire.global_position), 3.0)


func test_pause_key_twice_pauses_and_continues() -> void:
	await _play()
	_press_pause()
	assert_true(_pause_menu().is_open())
	assert_true(get_tree().paused)
	_press_pause()
	assert_false(_pause_menu().is_open())
	assert_false(get_tree().paused)


func test_restart_restores_the_player() -> void:
	await _play()
	var player: Player = _main.level.get_node("%Player") as Player
	var start: Vector3 = (_main.level.get_node("%PlayerSpawn") as Node3D).global_position
	player.health.take_damage(30.0)
	player.global_position += Vector3(5.0, 0.0, 0.0)
	_press_pause()
	(_pause_menu().get_node("%Restart") as BaseButton).pressed.emit()
	assert_true(player.stats.is_full_health())
	assert_almost_eq(player.global_position, start, Vector3.ONE * 0.1)


func test_pause_does_not_open_on_the_death_screen() -> void:
	await _play()
	(_main.level.get_node("%Player") as Player).kill()
	_press_pause()
	assert_false(_pause_menu().is_open())


func test_quit_and_play_again_brings_the_boss_back() -> void:
	await _play()
	_main.level.encounter.start()
	_main.level.encounter.defeat()
	_press_pause()
	await _choose("%Quit")
	assert_not_null(_title())
	assert_null(_main.level)
	await _play()
	assert_eq(_main.level.encounter.status, BossEncounter.Status.INACTIVE)
	assert_true((_main.level.get_node("%FogGate") as FogGate).is_wall_on())
	assert_false((_main.level.get_node("%Boss") as Boss).stats.is_dead())


func test_block_released_during_the_pause_does_not_stay_held() -> void:
	await _play()
	var player: Player = _main.level.get_node("%Player") as Player
	var event: InputEventAction = InputEventAction.new()
	event.action = player.controls.block
	event.pressed = true
	player.input_state.track(event)
	assert_true(player.input_state.is_block_held())
	_press_pause()
	_press_pause()
	assert_false(player.input_state.is_block_held())
