extends GutBaseTest


func _make_data(anim: StringName, reach: float, min_reach: float = 0.0) -> AttackData:
	var data: AttackData = AttackData.new()
	data.animation = anim
	data.reach = reach
	data.min_reach = min_reach
	data.move_distance = 2.0
	return data


func test_enemy_attack_availability_and_reach() -> void:
	var attack: EnemyAttack = EnemyAttack.new()
	attack.data = _make_data(AnimNames.ENEMY_ATTACK_A, 2.0, 0.5)
	add_child_autofree(attack)
	assert_eq(attack.reach(), 2.0)
	assert_true(attack.is_available(1.0))
	assert_false(attack.is_available(0.2))
	assert_false(attack.is_available(2.5))


func test_enemy_attack_turns_before_swing_and_moves_during_swing() -> void:
	var enemy: EnemyBasic = double(EnemyBasic).new()
	var target: Node3D = Node3D.new()
	add_child_autofree(target)
	stub(enemy, "model_animation_length").to_return(1.0)
	stub(enemy, "get_target").to_return(target)
	var attack: EnemyAttack = EnemyAttack.new()
	attack.data = _make_data(AnimNames.ENEMY_ATTACK_A, 2.0)
	add_child_autofree(attack)
	attack.begin(enemy)
	attack.physics_update(enemy, 0.1)
	assert_called(enemy, "turn_toward")
	assert_not_called(enemy, "move_forward")
	attack.on_hitbox_enabled(enemy)
	assert_called(enemy, "activate_hitbox")
	attack.physics_update(enemy, 0.1)
	assert_called(enemy, "move_forward")
	enemy.free()


func test_enemy_gap_closer_turns_during_turn_time_then_advances() -> void:
	var enemy: EnemyBasic = double(EnemyBasic).new()
	var target: Node3D = Node3D.new()
	add_child_autofree(target)
	stub(enemy, "model_animation_length").to_return(1.0)
	stub(enemy, "get_target").to_return(target)
	stub(enemy, "distance_to_target").to_return(3.5)
	var gap: EnemyGapCloserAttack = EnemyGapCloserAttack.new()
	gap.data = _make_data(AnimNames.ENEMY_ATTACK_LUNGE, 4.5, 2.2)
	gap.turn_time = 0.4
	gap.stop_distance = 1.4
	add_child_autofree(gap)
	gap.begin(enemy)
	gap.physics_update(enemy, 0.2)
	assert_called(enemy, "turn_toward")
	assert_not_called(enemy, "move_forward")
	gap.physics_update(enemy, 0.3)
	assert_called(enemy, "move_forward")
	enemy.free()
