extends GutBaseTest

var _hitbox: Hitbox
var _hurtbox: Hurtbox
var _attacker: Node3D
var _attack: AttackData


func before_each() -> void:
	_attacker = Node3D.new()
	add_child_autofree(_attacker)
	_hitbox = Hitbox.new()
	_hitbox.attacker = _attacker
	add_child_autofree(_hitbox)
	_hurtbox = Hurtbox.new()
	_hurtbox.owner_body = Node3D.new()
	add_child_autofree(_hurtbox.owner_body)
	add_child_autofree(_hurtbox)
	_attack = AttackData.new()
	watch_signals(_hitbox)
	watch_signals(_hurtbox)


func test_inactive_by_default() -> void:
	assert_false(_hitbox.is_active())
	assert_false(_hitbox.monitoring)
	assert_eq(_hitbox.collision_layer, 0)


func test_inactive_does_not_hit() -> void:
	assert_false(_hitbox.try_hit(_hurtbox))
	assert_signal_not_emitted(_hurtbox, "hit_received")


func test_activate_enables_monitoring() -> void:
	_hitbox.activate(_attack)
	assert_true(_hitbox.is_active())
	assert_true(_hitbox.monitoring)
	_hitbox.deactivate()
	assert_false(_hitbox.is_active())
	assert_false(_hitbox.monitoring)


func test_one_hit_per_activation() -> void:
	_hitbox.activate(_attack)
	assert_true(_hitbox.try_hit(_hurtbox))
	assert_false(_hitbox.try_hit(_hurtbox))
	assert_signal_emit_count(_hitbox, "hit_landed", 1)
	assert_signal_emit_count(_hurtbox, "hit_received", 1)


func test_new_activation_can_hit_again() -> void:
	_hitbox.activate(_attack)
	_hitbox.try_hit(_hurtbox)
	_hitbox.deactivate()
	_hitbox.activate(_attack)
	assert_true(_hitbox.try_hit(_hurtbox))
	assert_signal_emit_count(_hitbox, "hit_landed", 2)


func test_ignores_own_hurtbox() -> void:
	_hurtbox.owner_body = _attacker
	_hitbox.activate(_attack)
	assert_false(_hitbox.try_hit(_hurtbox))
	assert_signal_not_emitted(_hitbox, "hit_landed")


func test_deactivate_stops_hits() -> void:
	_hitbox.activate(_attack)
	_hitbox.deactivate()
	assert_false(_hitbox.try_hit(_hurtbox))


func test_dodged_hit_is_not_a_landed_hit() -> void:
	_hurtbox.invulnerable = true
	_hitbox.activate(_attack)
	_hitbox.try_hit(_hurtbox)
	assert_signal_not_emitted(_hitbox, "hit_landed")


func test_blocked_hit_lands_as_blocked() -> void:
	_attacker.global_position = Vector3(0.0, 0.0, -2.0)
	_hurtbox.blocking = true
	_hitbox.activate(_attack)
	_hitbox.try_hit(_hurtbox)
	assert_signal_emitted_with_parameters(_hitbox, "hit_landed", [_attack, true])
