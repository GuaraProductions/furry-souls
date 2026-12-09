extends GutBaseTest

const PLAYER_SCENE: String = "uid://4ch6dg6dsnrr"
const ENEMY_SCENE: String = "uid://dha5ge7u53e5h"

var _player: CharacterModel
var _enemy: CharacterModel


func before_each() -> void:
	_player = (load(PLAYER_SCENE) as PackedScene).instantiate() as CharacterModel
	_enemy = (load(ENEMY_SCENE) as PackedScene).instantiate() as CharacterModel
	add_child_autofree(_player)
	add_child_autofree(_enemy)


func test_socket_accessors() -> void:
	assert_not_null(_player.get_weapon_socket())
	assert_not_null(_player.get_shield_socket())
	assert_not_null(_enemy.get_weapon_socket())
	assert_null(_enemy.get_shield_socket())


func test_play_and_length() -> void:
	_player.play(AnimNames.JOG)
	var player: AnimationPlayer = _player.get_node("%AnimationPlayer")
	assert_eq(player.current_animation, String(AnimNames.JOG))
	assert_almost_eq(_player.animation_length(AnimNames.ROLL), 0.8, 0.01)
	assert_eq(_player.animation_length(&"does_not_exist"), 0.0)
	assert_push_warning_count(1)


func test_one_shot_restarts_when_asked_again() -> void:
	var player: AnimationPlayer = _player.get_node("%AnimationPlayer")
	_player.play(AnimNames.ATTACK_LIGHT_1)
	player.advance(0.3)
	assert_gt(_player.current_position(), 0.25)
	_player.play(AnimNames.ATTACK_LIGHT_1)
	assert_lt(_player.current_position(), 0.05)


func test_events_fire_and_animation_finishes() -> void:
	var player: AnimationPlayer = _player.get_node("%AnimationPlayer")
	var events: AnimationEvents = _player.get_events()
	watch_signals(events)
	watch_signals(_player)
	_player.play(AnimNames.ATTACK_LIGHT_1, 0.0)
	var step: float = 0.05
	for i in 20:
		player.advance(step)
	await wait_frames(2)  # method tracks call deferred
	assert_signal_emitted(events, "hitbox_enabled")
	assert_signal_emitted(events, "hitbox_disabled")
	assert_signal_emitted(events, "action_ended")
	assert_signal_emitted(_player, "animation_finished")


func test_event_time_finds_the_first_event_or_gives_minus_one() -> void:
	var on: float = _player.event_time(AnimNames.ROLL, AnimationEvents.METHOD_IFRAMES_ON)
	var off: float = _player.event_time(AnimNames.ROLL, AnimationEvents.METHOD_IFRAMES_OFF)
	assert_gte(on, 0.0)
	assert_gt(off, on)
	assert_eq(_player.event_time(AnimNames.ROLL, AnimationEvents.METHOD_AOE_ON), -1.0)
	assert_eq(_player.event_time(&"does_not_exist", AnimationEvents.METHOD_AOE_ON), -1.0)
