extends GutBaseTest

const FEEL_SCENE: PackedScene = preload("uid://ccombatfeel1a")

var _feel: CombatFeel
var _weapon: Hitbox
var _hurtbox: Hurtbox
var _attack: AttackData
var _default_swing: AudioStream


func before_each() -> void:
	var body: Node3D = Node3D.new()
	add_child_autofree(body)
	_weapon = Hitbox.new()
	_weapon.attacker = body
	body.add_child(_weapon)
	_hurtbox = Hurtbox.new()
	_hurtbox.owner_body = body
	body.add_child(_hurtbox)
	_default_swing = AudioStreamWAV.new()
	_feel = FEEL_SCENE.instantiate()
	_feel.weapon_hitbox = _weapon
	_feel.hurtbox = _hurtbox
	_feel.default_swing = _default_swing
	_feel.block_sound = AudioStreamWAV.new()
	body.add_child(_feel)
	_attack = AttackData.new()
	_attack.hit_stop = 0.1
	watch_signals(_feel)


func _stream(player: String) -> AudioStream:
	return (_feel.get_node(player) as AudioStreamPlayer3D).stream


func test_freeze_starts_and_ends_once() -> void:
	_feel.freeze(0.1)
	assert_true(_feel.is_frozen())
	_feel._physics_process(0.06)
	assert_true(_feel.is_frozen())
	_feel._physics_process(0.06)
	assert_false(_feel.is_frozen())
	assert_signal_emit_count(_feel, "freeze_changed", 2)


func test_longer_freeze_wins() -> void:
	_feel.freeze(0.1)
	_feel.freeze(0.02)
	_feel._physics_process(0.05)
	assert_true(_feel.is_frozen())


func test_zero_scale_never_freezes() -> void:
	_feel.hit_stop_scale = 0.0
	_feel.freeze(0.1)
	assert_false(_feel.is_frozen())


func test_swing_in_the_air_sounds_without_a_freeze() -> void:
	_weapon.activate(_attack)
	assert_same(_stream("%Swing"), _default_swing)
	assert_false(_feel.is_frozen())


func test_attack_sound_replaces_the_default_swing() -> void:
	_attack.swing_sound = AudioStreamWAV.new()
	_weapon.activate(_attack)
	assert_same(_stream("%Swing"), _attack.swing_sound)


func test_received_and_blocked_hits_freeze_with_their_own_sound() -> void:
	var attacker: Node3D = Node3D.new()
	add_child_autofree(attacker)
	attacker.global_position = Vector3(0.0, 0.0, -2.0)
	_hurtbox.receive_hit(_attack, attacker)
	assert_true(_feel.is_frozen())
	assert_same(_stream("%Impact"), _feel.hurt_sound)
	_hurtbox.blocking = true
	_hurtbox.receive_hit(_attack, attacker)
	assert_same(_stream("%Impact"), _feel.block_sound)


func test_landed_strike_freezes_the_attacker_and_shakes() -> void:
	var other: Hurtbox = Hurtbox.new()
	other.owner_body = Node3D.new()
	add_child_autofree(other.owner_body)
	add_child_autofree(other)
	_attack.camera_shake = 0.3
	_weapon.activate(_attack)
	_weapon.try_hit(other)
	assert_true(_feel.is_frozen())
	assert_signal_emitted_with_parameters(_feel, "shake_requested", [0.3])


func _bursting(burst: String) -> int:
	var count: int = 0
	for emitter: GPUParticles3D in _feel.get_node(burst).get_children():
		count += int(emitter.emitting)
	return count


func _attacker_in_front() -> Node3D:
	var attacker: Node3D = Node3D.new()
	add_child_autofree(attacker)
	attacker.global_position = Vector3(0.0, 0.0, -2.0)
	return attacker


func test_received_hit_gives_blood_and_no_sparks() -> void:
	_hurtbox.receive_hit(_attack, _attacker_in_front())
	assert_eq(_bursting("%Blood"), 1)
	assert_eq(_bursting("%Sparks"), 0)
	assert_signal_emit_count(_feel, "hurt", 1)


func test_blocked_hit_gives_sparks_and_no_blood() -> void:
	_hurtbox.blocking = true
	_hurtbox.receive_hit(_attack, _attacker_in_front())
	assert_eq(_bursting("%Sparks"), 1)
	assert_eq(_bursting("%Blood"), 0)
	assert_signal_not_emitted(_feel, "hurt")


func test_dodged_hit_gives_no_effect() -> void:
	_hurtbox.invulnerable = true
	_hurtbox.receive_hit(_attack, _attacker_in_front())
	assert_eq(_bursting("%Blood") + _bursting("%Sparks"), 0)
	assert_signal_not_emitted(_feel, "hurt")


func test_second_hit_keeps_the_first_burst() -> void:
	var attacker: Node3D = _attacker_in_front()
	_hurtbox.receive_hit(_attack, attacker)
	_hurtbox.receive_hit(_attack, attacker)
	assert_eq(_bursting("%Blood"), 2)
