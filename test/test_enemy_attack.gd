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


func test_enemy_attack_stands_in_the_windup_and_steps_with_the_swing() -> void:
	var enemy: EnemyBasic = double(EnemyBasic).new()
	var target: Node3D = Node3D.new()
	add_child_autofree(target)
	var model: CharacterModel = double(CharacterModel).new()
	stub(model, "swing_window").to_return(Vector2(0.5, 0.7))
	stub(enemy, "get_model").to_return(model)
	stub(enemy, "get_target").to_return(target)
	var attack: EnemyAttack = EnemyAttack.new()
	attack.data = _make_data(AnimNames.ENEMY_ATTACK_A, 2.0)
	add_child_autofree(attack)
	stub(enemy, "distance_to_target").to_return(2.0)
	attack.step_lead = 0.2
	attack.begin(enemy)
	attack.physics_update(enemy, 0.2)
	assert_called(enemy, "turn_toward")
	assert_not_called(enemy, "move_forward")
	attack.physics_update(enemy, 0.15)
	assert_call_count(enemy, "move_forward", 1)
	attack.on_hitbox_enabled(enemy)
	assert_called(enemy, "activate_hitbox")
	attack.physics_update(enemy, 0.4)
	assert_call_count(enemy, "move_forward", 1)
	enemy.free()
	model.free()


func test_enemy_gap_closer_turns_during_turn_time_then_advances() -> void:
	var enemy: EnemyBasic = double(EnemyBasic).new()
	var target: Node3D = Node3D.new()
	add_child_autofree(target)
	var model: CharacterModel = double(CharacterModel).new()
	stub(model, "swing_window").to_return(Vector2(0.5, 0.7))
	stub(enemy, "get_model").to_return(model)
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
	model.free()
