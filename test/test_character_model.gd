extends GutBaseTest


func test_socket_accessors() -> void:
	var player: CharacterModel = (load("uid://4ch6dg6dsnrr") as PackedScene).instantiate() as CharacterModel
	var enemy: CharacterModel = (load("uid://dha5ge7u53e5h") as PackedScene).instantiate() as CharacterModel
	add_child_autofree(player)
	add_child_autofree(enemy)
	assert_not_null(player.get_weapon_socket())
	assert_not_null(player.get_shield_socket())
	assert_not_null(enemy.get_weapon_socket())
	assert_null(enemy.get_shield_socket())

const PLAYER_SCENE: String = "uid://4ch6dg6dsnrr"
const ENEMY_SCENE: String = "uid://dha5ge7u53e5h"
const REL_TOLERANCE: float = 0.10

# Target length in seconds. Looping and "original" animations use the source clip length.
const LENGTHS: Dictionary = {
	AnimNames.IDLE: 1.667, AnimNames.JOG: 0.933, AnimNames.SPRINT: 0.667,
	AnimNames.ROLL: 0.8, AnimNames.ATTACK_LIGHT_1: 0.8, AnimNames.ATTACK_LIGHT_2: 0.85,
	AnimNames.ATTACK_HEAVY: 1.2, AnimNames.BLOCK: 2.5, AnimNames.BLOCK_HIT: 0.5,
	AnimNames.GUARD_BREAK: 1.0, AnimNames.DRINK: 1.4, AnimNames.HIT: 0.4,
	AnimNames.DEATH: 2.4, AnimNames.ENEMY_ATTACK_A: 1.2, AnimNames.ENEMY_ATTACK_B: 1.8,
}
const LOOPED: Array[StringName] = [AnimNames.IDLE, AnimNames.JOG, AnimNames.SPRINT, AnimNames.BLOCK]
const ATTACKS: Array[StringName] = [
	AnimNames.ATTACK_LIGHT_1, AnimNames.ATTACK_LIGHT_2, AnimNames.ATTACK_HEAVY,
	AnimNames.ENEMY_ATTACK_A, AnimNames.ENEMY_ATTACK_B,
]

var _player: CharacterModel
var _enemy: CharacterModel


func before_each() -> void:
	_player = (load(PLAYER_SCENE) as PackedScene).instantiate() as CharacterModel
	_enemy = (load(ENEMY_SCENE) as PackedScene).instantiate() as CharacterModel
	add_child_autofree(_player)
	add_child_autofree(_enemy)


## Times of the method calls with this name in the animation.
func _times(anim: Animation, method: StringName) -> Array[float]:
	var times: Array[float] = []
	for ti in anim.get_track_count():
		if anim.track_get_type(ti) != Animation.TYPE_METHOD:
			continue
		for ki in anim.track_get_key_count(ti):
			var value: Dictionary = anim.track_get_key_value(ti, ki)
			if value["method"] == method:
				times.append(anim.track_get_key_time(ti, ki))
	return times


func _clip(model: CharacterModel, anim: StringName) -> Animation:
	var player: AnimationPlayer = model.get_node("%AnimationPlayer")
	return player.get_animation(anim)


func test_models_are_character_models() -> void:
	assert_not_null(_player)
	assert_not_null(_enemy)


func test_player_has_all_animations() -> void:
	var player: AnimationPlayer = _player.get_node("%AnimationPlayer")
	for anim: StringName in AnimNames.PLAYER_ANIMATIONS:
		assert_true(player.has_animation(anim), "player missing %s" % anim)


func test_enemy_has_all_animations() -> void:
	var player: AnimationPlayer = _enemy.get_node("%AnimationPlayer")
	for anim: StringName in AnimNames.ENEMY_BASIC_ANIMATIONS:
		assert_true(player.has_animation(anim), "enemy missing %s" % anim)


func test_attacks_have_one_ordered_hit_window() -> void:
	for anim_name in ATTACKS:
		var model: CharacterModel = _enemy if anim_name in AnimNames.ENEMY_BASIC_ANIMATIONS else _player
		var clip: Animation = _clip(model, anim_name)
		var on: Array[float] = _times(clip, AnimationEvents.METHOD_HITBOX_ON)
		var off: Array[float] = _times(clip, AnimationEvents.METHOD_HITBOX_OFF)
		assert_eq(on.size(), 1, "%s hitbox_on count" % anim_name)
		assert_eq(off.size(), 1, "%s hitbox_off count" % anim_name)
		if on.size() == 1 and off.size() == 1:
			assert_true(on[0] > 0.0 and on[0] < off[0], "%s on < off" % anim_name)
			assert_true(off[0] < clip.length, "%s off inside length" % anim_name)


func test_roll_has_iframes() -> void:
	var clip: Animation = _clip(_player, AnimNames.ROLL)
	var on: Array[float] = _times(clip, AnimationEvents.METHOD_IFRAMES_ON)
	var off: Array[float] = _times(clip, AnimationEvents.METHOD_IFRAMES_OFF)
	assert_eq(on.size(), 1)
	assert_eq(off.size(), 1)
	assert_lt(on[0], off[0])
	assert_lt(off[0], clip.length)


func test_drink_has_one_heal_point() -> void:
	var clip: Animation = _clip(_player, AnimNames.DRINK)
	var heal: Array[float] = _times(clip, AnimationEvents.METHOD_HEAL_POINT)
	assert_eq(heal.size(), 1)
	assert_between(heal[0], 0.0, clip.length)


func test_one_shots_have_action_end_and_loops_are_looped() -> void:
	var all: Array[StringName] = []
	for anim_name in AnimNames.PLAYER_ANIMATIONS:
		all.append(anim_name)
	for anim_name in [AnimNames.ENEMY_ATTACK_A, AnimNames.ENEMY_ATTACK_B]:
		all.append(anim_name)
	for anim_name in all:
		var model: CharacterModel = _enemy if anim_name in AnimNames.ENEMY_BASIC_ANIMATIONS \
				and anim_name != AnimNames.IDLE else _player
		var clip: Animation = _clip(model, anim_name)
		var ends: Array[float] = _times(clip, AnimationEvents.METHOD_ACTION_END)
		if anim_name in LOOPED:
			assert_eq(clip.loop_mode, Animation.LOOP_LINEAR, "%s loops" % anim_name)
			assert_eq(ends.size(), 0, "%s has no action_end" % anim_name)
		else:
			assert_eq(clip.loop_mode, Animation.LOOP_NONE, "%s one-shot" % anim_name)
			assert_eq(ends.size(), 1, "%s action_end" % anim_name)
			if ends.size() == 1:
				assert_between(ends[0], clip.length - 0.05, clip.length)


func test_durations_match_the_table() -> void:
	for anim_name: StringName in LENGTHS:
		var model: CharacterModel = _enemy if anim_name in AnimNames.ENEMY_BASIC_ANIMATIONS \
				and anim_name != AnimNames.IDLE else _player
		var expected: float = LENGTHS[anim_name]
		assert_almost_eq(model.animation_length(anim_name), expected, expected * REL_TOLERANCE,
				"%s length" % anim_name)


func test_enemy_windup_times() -> void:
	var a: Array[float] = _times(_clip(_enemy, AnimNames.ENEMY_ATTACK_A), AnimationEvents.METHOD_HITBOX_ON)
	var b: Array[float] = _times(_clip(_enemy, AnimNames.ENEMY_ATTACK_B), AnimationEvents.METHOD_HITBOX_ON)
	assert_almost_eq(a[0], 0.5, 0.1)
	assert_almost_eq(b[0], 1.0, 0.15)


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


func test_sockets_exist() -> void:
	assert_not_null(_player.get_node_or_null("%WeaponSocket"))
	assert_not_null(_player.get_node_or_null("%ShieldSocket"))
	assert_not_null(_enemy.get_node_or_null("%WeaponSocket"))
	assert_null(_enemy.get_node_or_null("%ShieldSocket"))
	assert_true(_player.get_node("%WeaponSocket") is BoneAttachment3D)


# ------------------------------------------------------------------ boss model

const BOSS_SCENE: String = "res://game/entity/models/boss_model.tscn"
const BOSS_ONE_SHOTS: Array[StringName] = [
	AnimNames.DEATH, AnimNames.BOSS_OVERHEAD, AnimNames.BOSS_COMBO, AnimNames.BOSS_DASH,
	AnimNames.BOSS_LEAP, AnimNames.BOSS_LONG_COMBO, AnimNames.BOSS_HOOK,
	AnimNames.BOSS_PHASE_SHIFT, AnimNames.BOSS_POSTURE_BREAK,
]
const BOSS_LENGTHS: Dictionary = {
	AnimNames.BOSS_OVERHEAD: 1.8, AnimNames.BOSS_COMBO: 2.2, AnimNames.BOSS_DASH: 1.4,
	AnimNames.BOSS_LEAP: 2.0, AnimNames.BOSS_LONG_COMBO: 2.6, AnimNames.BOSS_HOOK: 1.0,
	AnimNames.BOSS_PHASE_SHIFT: 1.5, AnimNames.BOSS_POSTURE_BREAK: 2.0,
}


func _boss() -> CharacterModel:
	var boss: CharacterModel = (load(BOSS_SCENE) as PackedScene).instantiate() as CharacterModel
	add_child_autofree(boss)
	return boss


func test_boss_has_all_animations() -> void:
	var player: AnimationPlayer = _boss().get_node("%AnimationPlayer")
	for anim: StringName in AnimNames.BOSS_ANIMATIONS:
		assert_true(player.has_animation(anim), "boss missing %s" % anim)


func test_boss_durations_match_the_table() -> void:
	var boss: CharacterModel = _boss()
	for anim_name: StringName in BOSS_LENGTHS:
		var expected: float = BOSS_LENGTHS[anim_name]
		assert_almost_eq(boss.animation_length(anim_name), expected, expected * REL_TOLERANCE,
				"%s length" % anim_name)


func test_boss_hitbox_windows_are_ordered_pairs() -> void:
	var boss: CharacterModel = _boss()
	var expected_counts: Dictionary = {
		AnimNames.BOSS_OVERHEAD: 1, AnimNames.BOSS_COMBO: 3, AnimNames.BOSS_DASH: 1,
		AnimNames.BOSS_LONG_COMBO: 2, AnimNames.BOSS_HOOK: 1,
	}
	for anim_name: StringName in expected_counts:
		var clip: Animation = _clip(boss, anim_name)
		var on: Array[float] = _times(clip, AnimationEvents.METHOD_HITBOX_ON)
		var off: Array[float] = _times(clip, AnimationEvents.METHOD_HITBOX_OFF)
		on.sort()
		off.sort()
		assert_eq(on.size(), expected_counts[anim_name], "%s hitbox_on count" % anim_name)
		assert_eq(off.size(), on.size(), "%s hitbox_off count" % anim_name)
		if on.size() != off.size():
			continue
		for i in on.size():
			assert_true(on[i] > 0.0 and on[i] < off[i], "%s window %d on < off" % [anim_name, i])
			assert_true(off[i] < clip.length, "%s window %d inside length" % [anim_name, i])
			if i + 1 < on.size():
				assert_true(off[i] < on[i + 1], "%s window %d ends before the next" % [anim_name, i])


func test_boss_windups_give_a_clear_warning() -> void:
	var boss: CharacterModel = _boss()
	var overhead: Array[float] = _times(_clip(boss, AnimNames.BOSS_OVERHEAD), AnimationEvents.METHOD_HITBOX_ON)
	var hook: Array[float] = _times(_clip(boss, AnimNames.BOSS_HOOK), AnimationEvents.METHOD_HITBOX_ON)
	assert_gte(overhead[0], 0.8)
	assert_almost_eq(hook[0], 0.35, 0.1)


func test_boss_leap_has_an_aoe_pair_at_the_impact() -> void:
	var clip: Animation = _clip(_boss(), AnimNames.BOSS_LEAP)
	var on: Array[float] = _times(clip, AnimationEvents.METHOD_AOE_ON)
	var off: Array[float] = _times(clip, AnimationEvents.METHOD_AOE_OFF)
	assert_eq(on.size(), 1)
	assert_eq(off.size(), 1)
	if on.size() == 1 and off.size() == 1:
		assert_lt(on[0], off[0])
		assert_almost_eq(off[0] - on[0], 0.15, 0.05)
		assert_lt(off[0], clip.length)
		assert_gt(on[0], clip.length * 0.3)


func test_boss_one_shots_end_and_loops_loop() -> void:
	var boss: CharacterModel = _boss()
	for anim_name: StringName in AnimNames.BOSS_ANIMATIONS:
		var clip: Animation = _clip(boss, anim_name)
		var ends: Array[float] = _times(clip, AnimationEvents.METHOD_ACTION_END)
		if anim_name in BOSS_ONE_SHOTS:
			assert_eq(clip.loop_mode, Animation.LOOP_NONE, "%s one-shot" % anim_name)
			assert_eq(ends.size(), 1, "%s action_end" % anim_name)
			if ends.size() == 1:
				assert_between(ends[0], clip.length - 0.05, clip.length)
		else:
			assert_eq(clip.loop_mode, Animation.LOOP_LINEAR, "%s loops" % anim_name)
			assert_eq(ends.size(), 0, "%s has no action_end" % anim_name)


func test_boss_has_a_weapon_socket_and_no_shield() -> void:
	var boss: CharacterModel = _boss()
	assert_not_null(boss.get_weapon_socket())
	assert_null(boss.get_shield_socket())
	assert_null(boss.get_node_or_null("%ShieldSocket"))
	assert_true(boss.get_node("%WeaponSocket") is BoneAttachment3D)
