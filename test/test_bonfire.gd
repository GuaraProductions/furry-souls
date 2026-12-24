extends GutBaseTest

const PLAYER_SCENE: String = "uid://bxgqkkryaqyqx"
const BONFIRE_SCENE: String = "uid://cai2oprbl7vw3"
const NEAR: Vector3 = Vector3(0.0, 0.0, 1.2)
const FAR: Vector3 = Vector3(0.0, 0.0, 12.0)

var _player: Player
var _bonfire: Bonfire
var _stats: CharacterStats
var _area: AreaState


func before_each() -> void:
	_stats = CharacterStats.new()
	_area = AreaState.new()
	_player = (load(PLAYER_SCENE) as PackedScene).instantiate() as Player
	_player.stats = _stats
	_player.area_state = _area
	for path: String in ["%Stamina", "%Health"]:
		var component: Node = _player.get_node(path)
		component.stats = _stats
		component.area_state = _area
	add_child_autofree(_player)
	_bonfire = (load(BONFIRE_SCENE) as PackedScene).instantiate() as Bonfire
	_bonfire.area_state = _area
	add_child_autofree(_bonfire)
	_stats.health = 30.0
	_stats.flask_charges = 0
	watch_signals(_area)


func _stand_at(position: Vector3) -> void:
	_player.global_position = position
	await wait_physics_frames(3)


func _press_interact() -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = _player.controls.interact
	event.pressed = true
	_player._unhandled_input(event)


func _end_animation() -> void:
	_player.model.get_events().action_end()


func _state() -> StringName:
	return _player.state_machine.current_name()


func _prompt() -> Label3D:
	return _bonfire.get_node("%Prompt") as Label3D


func test_rest_restores_health_and_flasks_with_one_reset() -> void:
	await _stand_at(NEAR)
	_press_interact()
	assert_eq(_state(), PlayerStates.REST)
	assert_true(_player.hurtbox.invulnerable)
	assert_false(_prompt().visible)
	assert_signal_emit_count(_area, "reset_requested", 0)
	_end_animation()
	assert_signal_emit_count(_area, "reset_requested", 1)
	assert_eq(_stats.health, _stats.max_health)
	assert_eq(_stats.flask_charges, _stats.flask_max)
	assert_eq(_state(), PlayerStates.IDLE)
	assert_false(_player.hurtbox.invulnerable)
	assert_true(_prompt().visible)


func test_near_without_interact_does_not_reset() -> void:
	await _stand_at(NEAR)
	_end_animation()
	assert_true(_prompt().visible)
	assert_signal_emit_count(_area, "reset_requested", 0)


func test_far_player_cannot_rest() -> void:
	await _stand_at(FAR)
	_press_interact()
	assert_ne(_state(), PlayerStates.REST)
	assert_false(_prompt().visible)
	assert_signal_emit_count(_area, "reset_requested", 0)


func test_leaving_keeps_the_interactable_of_another_object() -> void:
	await _stand_at(NEAR)
	var other: Bonfire = autofree(Bonfire.new()) as Bonfire
	_player.set_interactable(other)
	_player.clear_interactable(_bonfire)
	assert_eq(_player._interactable, other)


func test_interact_while_resting_does_not_restart() -> void:
	await _stand_at(NEAR)
	_press_interact()
	var player: AnimationPlayer = _player.model.get_node("%AnimationPlayer")
	player.advance(0.5)
	_press_interact()
	assert_gt(_player.model.current_position(), 0.4)
	_end_animation()
	assert_signal_emit_count(_area, "reset_requested", 1)


func test_death_interrupts_the_rest() -> void:
	await _stand_at(NEAR)
	_press_interact()
	_player.kill()
	_end_animation()
	assert_signal_emit_count(_area, "reset_requested", 0)
	_area.request_reset() # The death screen does this.
	_end_animation()
	assert_signal_emit_count(_area, "reset_requested", 1)
	_press_interact()
	_end_animation()
	assert_signal_emit_count(_area, "reset_requested", 2)


func test_area_reset_interrupts_the_rest() -> void:
	await _stand_at(NEAR)
	_press_interact()
	_area.request_reset()
	assert_eq(_state(), PlayerStates.IDLE)
	_end_animation()
	assert_signal_emit_count(_area, "reset_requested", 1)
	assert_true(_prompt().visible)
	_press_interact()
	assert_eq(_state(), PlayerStates.REST)
	_end_animation()
	assert_signal_emit_count(_area, "reset_requested", 2)
