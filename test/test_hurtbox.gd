extends GutBaseTest

var _hurtbox: Hurtbox
var _attacker: Node3D
var _attack: AttackData


func before_each() -> void:
	_hurtbox = Hurtbox.new()
	_hurtbox.owner_body = Node3D.new()
	add_child_autofree(_hurtbox.owner_body)
	add_child_autofree(_hurtbox)
	_attacker = Node3D.new()
	add_child_autofree(_attacker)
	_attack = AttackData.new()
	watch_signals(_hurtbox)


func _place_attacker(pos: Vector3) -> void:
	_attacker.global_position = pos


func test_hit_received_when_not_blocking() -> void:
	_place_attacker(Vector3(0, 0, -2))
	_hurtbox.receive_hit(_attack, _attacker)
	assert_signal_emitted_with_parameters(_hurtbox, "hit_received", [_attack, _attacker])
	assert_signal_not_emitted(_hurtbox, "hit_blocked")


func test_invulnerable_ignores_hit() -> void:
	_hurtbox.invulnerable = true
	_hurtbox.blocking = true
	_place_attacker(Vector3(0, 0, -2))
	_hurtbox.receive_hit(_attack, _attacker)
	assert_signal_not_emitted(_hurtbox, "hit_received")
	assert_signal_not_emitted(_hurtbox, "hit_blocked")


func test_block_from_front() -> void:
	_hurtbox.blocking = true
	_place_attacker(Vector3(0, 0, -2))
	_hurtbox.receive_hit(_attack, _attacker)
	assert_signal_emitted(_hurtbox, "hit_blocked")
	assert_signal_not_emitted(_hurtbox, "hit_received")


func test_block_fails_from_side() -> void:
	_hurtbox.blocking = true
	_place_attacker(Vector3(2, 0, 0))
	_hurtbox.receive_hit(_attack, _attacker)
	assert_signal_emitted(_hurtbox, "hit_received")
	assert_signal_not_emitted(_hurtbox, "hit_blocked")


func test_block_fails_from_back() -> void:
	_hurtbox.blocking = true
	_place_attacker(Vector3(0, 0, 2))
	_hurtbox.receive_hit(_attack, _attacker)
	assert_signal_emitted(_hurtbox, "hit_received")


func test_front_follows_rotation() -> void:
	_hurtbox.rotation_degrees.y = 180.0
	assert_true(_hurtbox.is_in_front(Vector3(0, 0, 2)))
	assert_false(_hurtbox.is_in_front(Vector3(0, 0, -2)))


func test_is_in_front_ignores_height() -> void:
	assert_true(_hurtbox.is_in_front(Vector3(0, 5, -2)))


func test_contact_is_on_the_attacker_side_at_the_blade_height() -> void:
	_hurtbox.contact_radius = 0.5
	_hurtbox.contact_heights = Vector2(0.5, 1.5)
	_attacker.global_position = _hurtbox.global_position + Vector3(0.0, 0.0, -2.0)
	_hurtbox.receive_hit(_attack, _attacker, _hurtbox.global_position.y + 1.0)
	assert_almost_eq(_hurtbox.contact_point, _hurtbox.global_position + Vector3(0.0, 1.0, -0.5), Vector3.ONE * 0.001)
	_hurtbox.receive_hit(_attack, _attacker, _hurtbox.global_position.y + 9.0)
	assert_almost_eq(_hurtbox.contact_point.y, _hurtbox.global_position.y + 1.5, 0.001)


func test_contact_direction_follows_the_blade() -> void:
	_attacker.global_position = _hurtbox.global_position + Vector3(0.0, 0.0, -2.0)
	_hurtbox.receive_hit(_attack, _attacker, 1.0, Vector3(0.2, 0.0, 0.0))
	assert_gt(_hurtbox.contact_direction.x, 0.1)
	assert_gt(_hurtbox.contact_direction.z, 0.1)
