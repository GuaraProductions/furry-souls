extends GutBaseTest

var _attack: BossAttack


func before_each() -> void:
	_attack = BossAttack.new()
	_attack.data = AttackData.new()
	_attack.data.reach = 5.0
	_attack.data.min_reach = 2.0
	add_child_autofree(_attack)


func test_phase_1_only() -> void:
	_attack.phases = BossAttack.PHASE_1
	assert_true(_attack.is_in_phase(1))
	assert_false(_attack.is_in_phase(2))


func test_phase_2_only() -> void:
	_attack.phases = BossAttack.PHASE_2
	assert_false(_attack.is_in_phase(1))
	assert_true(_attack.is_in_phase(2))


func test_both_phases() -> void:
	_attack.phases = BossAttack.PHASE_1 | BossAttack.PHASE_2
	assert_true(_attack.is_in_phase(1))
	assert_true(_attack.is_in_phase(2))


func test_invalid_phase_is_never_in_phase() -> void:
	_attack.phases = BossAttack.PHASE_1 | BossAttack.PHASE_2
	assert_false(_attack.is_in_phase(0))


func test_available_needs_phase_and_range() -> void:
	_attack.phases = BossAttack.PHASE_1
	assert_true(_attack.is_available(1, 3.0))
	assert_false(_attack.is_available(1, 1.0))
	assert_false(_attack.is_available(1, 6.0))
	assert_false(_attack.is_available(2, 3.0))


func test_available_is_false_without_data() -> void:
	_attack.data = null
	assert_false(_attack.is_available(1, 3.0))


func test_gap_closer_turns_during_windup_then_moves_forward() -> void:
	var boss: Boss = double(Boss).new()
	var target: Node3D = Node3D.new()
	add_child_autofree(target)
	target.global_position = Vector3(0.0, 0.0, -6.0)
	stub(boss, "model_swing_window").to_return(Vector2(0.6, 0.8))
	stub(boss, "get_target").to_return(target)
	stub(boss, "distance_to_target").to_return(6.0)
	var gap: BossGapCloserAttack = BossGapCloserAttack.new()
	gap.data = AttackData.new()
	gap.data.animation = AnimNames.BOSS_DASH
	gap.data.move_distance = 4.0
	gap.turn_time = 0.4
	gap.stop_distance = 1.5
	add_child_autofree(gap)
	gap.begin(boss)
	gap.physics_update(boss, 0.2)
	assert_called(boss, "turn_toward")
	assert_not_called(boss, "move_forward")
	gap.physics_update(boss, 0.3)
	assert_called(boss, "move_forward")
	boss.free()
