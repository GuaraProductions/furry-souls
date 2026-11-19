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
