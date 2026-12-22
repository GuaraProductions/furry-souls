extends GutBaseTest

var _hurtbox: Hurtbox
var _knockback: Knockback
var _attacker: Node3D
var _attack: AttackData


func before_each() -> void:
	_attacker = Node3D.new()
	add_child_autofree(_attacker)
	_hurtbox = Hurtbox.new()
	_hurtbox.owner_body = _attacker
	add_child_autofree(_hurtbox)
	_hurtbox.global_position = Vector3(0.0, 0.0, -1.0)
	_hurtbox.rotation.y = PI # Faces the attacker.
	_knockback = Knockback.new()
	_knockback.hurtbox = _hurtbox
	_knockback.push_time = 0.4
	add_child_autofree(_knockback)
	_attack = AttackData.new()
	_attack.push_distance = 3.0


func _slide() -> Vector3:
	var moved: Vector3 = Vector3.ZERO
	for i: int in 60:
		moved += _knockback.tick(1.0 / 60.0) / 60.0
	return moved


func test_push_moves_the_full_distance_away_from_the_attacker() -> void:
	_hurtbox.receive_hit(_attack, _attacker)
	assert_almost_eq(_slide(), Vector3(0.0, 0.0, -3.0), Vector3.ONE * 0.01)
	assert_eq(_knockback.tick(0.1), Vector3.ZERO)


func test_the_shield_does_not_stop_the_push() -> void:
	_hurtbox.blocking = true
	assert_eq(_hurtbox.receive_hit(_attack, _attacker), Hurtbox.Outcome.BLOCKED)
	assert_almost_eq(_slide().length(), 3.0, 0.01)


func test_a_dodged_hit_does_not_push() -> void:
	_hurtbox.invulnerable = true
	_hurtbox.receive_hit(_attack, _attacker)
	assert_eq(_slide(), Vector3.ZERO)


func test_an_attack_without_push_does_not_move() -> void:
	_attack.push_distance = 0.0
	_hurtbox.receive_hit(_attack, _attacker)
	assert_eq(_slide(), Vector3.ZERO)
