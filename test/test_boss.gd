extends GutBaseTest

const BOSS_SCENE: PackedScene = preload("uid://bsbs6k3m9q2vz")

var _boss: Boss
var _target: Node3D
var _stats: CharacterStats
var _area: AreaState
var _encounter: BossEncounter
var _moveset: BossMoveset
var _close: AttackData
var _gap: AttackData
var _p2_close: AttackData
var _both_far: AttackData
var _close_node: BossAttack
var _hit_attack: AttackData


func _make_attack(anim: StringName, reach: float, min_reach: float) -> AttackData:
	var attack: AttackData = AttackData.new()
	attack.animation = anim
	attack.reach = reach
	attack.min_reach = min_reach
	return attack


## Replaces the attacks of the scene with one BossAttack node for each entry.
func _set_attacks(entries: Array[Array]) -> void:
	var attack_state: Node = _boss.get_node("StateMachine/Attack")
	for child: Node in attack_state.get_children():
		attack_state.remove_child(child)
		child.free()
	for entry: Array in entries:
		var node: BossAttack = BossAttack.new()
		node.data = entry[0]
		node.phases = entry[1]
		attack_state.add_child(node)
	_close_node = attack_state.get_child(0) as BossAttack


func before_each() -> void:
	_stats = CharacterStats.new()
	_stats.max_health = 100.0
	_area = AreaState.new()
	_encounter = BossEncounter.new()
	_close = _make_attack(AnimNames.BOSS_OVERHEAD, 3.0, 0.0)
	_gap = _make_attack(AnimNames.BOSS_DASH, 9.0, 4.0)
	_p2_close = _make_attack(AnimNames.BOSS_QUICK_SLASH, 3.0, 0.0)
	_both_far = _make_attack(AnimNames.BOSS_LEAP, 19.0, 18.0)
	_moveset = BossMoveset.new()
	_hit_attack = AttackData.new()
	_hit_attack.damage = 10.0
	_hit_attack.posture_damage = 0.0
	_target = Node3D.new()
	add_child_autofree(_target)
	_target.global_position = Vector3(20.0, 0.0, 0.0)
	_boss = BOSS_SCENE.instantiate()
	_boss.stats = _stats
	_boss.moveset = _moveset
	_boss.encounter = _encounter
	_boss.area_state = _area
	_boss.target = _target
	_boss.rng_seed = 5
	_set_attacks([
		[_close, BossAttack.PHASE_1],
		[_gap, BossAttack.PHASE_1],
		[_p2_close, BossAttack.PHASE_2],
		[_both_far, BossAttack.PHASE_1 | BossAttack.PHASE_2],
	])
	add_child_autofree(_boss)


func _machine() -> StateMachine:
	return _boss.get_node("%StateMachine")


func _state() -> StringName:
	return _machine().current_name()


func _tick(delta: float = 0.1) -> void:
	_machine().physics_update(delta)


func _hit(attack: AttackData = null) -> void:
	var hurtbox: Hurtbox = _boss.get_node("%Hurtbox")
	hurtbox.receive_hit(_hit_attack if attack == null else attack, _target)


func _go(state: StringName) -> void:
	_machine().transition_to(state)


func test_choose_attack_close_range_picks_only_close_attack() -> void:
	for i: int in 10:
		assert_eq(_boss.choose_attack(2.0).data, _close)


func test_choose_attack_mid_range_picks_only_gap_closer() -> void:
	for i: int in 10:
		assert_eq(_boss.choose_attack(6.0).data, _gap)


func test_choose_attack_picks_from_the_current_phase() -> void:
	_boss.phase = 2
	assert_eq(_boss.choose_attack(2.0).data, _p2_close)
	assert_null(_boss.choose_attack(6.0))


func test_choose_attack_returns_null_when_nothing_is_in_range() -> void:
	assert_null(_boss.choose_attack(3.5))
	assert_null(_boss.choose_attack(12.0))


func test_choose_attack_uses_both_when_both_are_in_range() -> void:
	_close.reach = 9.0
	_close.min_reach = 4.0
	var seen: Dictionary[BossAttack, bool] = {}
	for i: int in 40:
		seen[_boss.choose_attack(6.0)] = true
	assert_eq(seen.size(), 2)


func test_attack_in_both_phases_is_chosen_in_both() -> void:
	assert_eq(_boss.choose_attack(18.5).data, _both_far)
	_boss.phase = 2
	assert_eq(_boss.choose_attack(18.5).data, _both_far)


func test_recover_time_comes_from_the_recover_state() -> void:
	var recover: BossRecoverState = _boss.get_node("StateMachine/Recover")
	recover.recover_time = 0.3
	_go(BossStates.RECOVER)
	_tick(0.2)
	assert_eq(_state(), BossStates.RECOVER)
	_tick(0.2)
	assert_eq(_state(), BossStates.CHASE)


func test_stays_idle_without_started() -> void:
	_target.global_position = Vector3(1.0, 0.0, 0.0)
	_tick()
	assert_eq(_state(), BossStates.IDLE)


func test_leaves_idle_when_started() -> void:
	_encounter.start()
	_tick()
	assert_eq(_state(), BossStates.CHASE)


func test_chase_starts_attack_in_range() -> void:
	_encounter.start()
	_go(BossStates.CHASE)
	_target.global_position = Vector3(2.0, 0.0, 0.0)
	_tick()
	assert_eq(_state(), BossStates.ATTACK)


func test_attack_ends_in_recover_then_chase() -> void:
	_encounter.start()
	_target.global_position = Vector3(2.0, 0.0, 0.0)
	_go(BossStates.CHASE)
	_tick()
	_boss.get_events().hitbox_on()
	assert_true(_boss.get_node("%Hitbox").is_active())
	_boss.get_events().action_end()
	assert_eq(_state(), BossStates.RECOVER)
	assert_false(_boss.get_node("%Hitbox").is_active())
	_tick(5.0)
	assert_eq(_state(), BossStates.CHASE)


func test_aoe_events_drive_the_aoe_hitbox() -> void:
	_target.global_position = Vector3(2.0, 0.0, 0.0)
	_encounter.start()
	_go(BossStates.CHASE)
	_tick()
	var aoe: Hitbox = _boss.get_node("%AoeHitbox")
	_boss.get_events().aoe_on()
	assert_true(aoe.is_active())
	_boss.get_events().aoe_off()
	assert_false(aoe.is_active())


func test_aoe_with_shake_radius_emits_impact_landed() -> void:
	var attack: AttackData = AttackData.new()
	attack.camera_shake = 0.8
	attack.shake_radius = 15.0
	watch_signals(_boss)
	_boss.activate_aoe(attack)
	assert_signal_emitted_with_parameters(_boss, "impact_landed", [_boss.global_position, attack])


func test_aoe_without_shake_radius_emits_no_impact() -> void:
	var attack: AttackData = AttackData.new()
	attack.camera_shake = 0.8
	watch_signals(_boss)
	_boss.activate_aoe(attack)
	assert_signal_not_emitted(_boss, "impact_landed")


func test_single_hit_does_not_change_state() -> void:
	_go(BossStates.CHASE)
	_hit()
	assert_eq(_state(), BossStates.CHASE)
	_machine().transition_to(BossStates.ATTACK, {BossAttackState.MSG_ATTACK: _close_node})
	_hit()
	assert_eq(_state(), BossStates.ATTACK)
	_go(BossStates.RECOVER)
	_hit()
	assert_eq(_state(), BossStates.RECOVER)
	assert_eq(_stats.health, 70.0)


func test_posture_break_goes_to_posture_break_then_chase() -> void:
	_moveset.max_posture = 50.0
	_hit_attack.posture_damage = 60.0
	_go(BossStates.ATTACK)
	_hit()
	assert_eq(_state(), BossStates.POSTURE_BREAK)
	_tick(10.0)
	assert_eq(_state(), BossStates.CHASE)


func test_hits_below_max_posture_do_not_break() -> void:
	_moveset.max_posture = 50.0
	_hit_attack.posture_damage = 20.0
	_hit()
	_hit()
	assert_ne(_state(), BossStates.POSTURE_BREAK)


func test_phase_2_starts_once_at_threshold() -> void:
	_boss.get_node("%Health").take_damage(40.0)
	assert_eq(_state(), BossStates.IDLE)
	assert_eq(_boss.phase, 1)
	_boss.get_node("%Health").take_damage(10.0)
	assert_eq(_state(), BossStates.PHASE_SHIFT)
	_tick(10.0)
	assert_eq(_boss.phase, 2)
	assert_eq(_state(), BossStates.CHASE)
	_boss.get_node("%Health").take_damage(10.0)
	assert_eq(_state(), BossStates.CHASE)
	assert_eq(_boss.phase, 2)


func test_invulnerable_only_during_phase_shift() -> void:
	var hurtbox: Hurtbox = _boss.get_node("%Hurtbox")
	_boss.get_node("%Health").take_damage(50.0)
	assert_eq(_state(), BossStates.PHASE_SHIFT)
	assert_true(hurtbox.invulnerable)
	_hit()
	assert_eq(_stats.health, 50.0)
	_tick(10.0)
	assert_false(hurtbox.invulnerable)
	_hit()
	assert_eq(_stats.health, 40.0)


func test_posture_break_during_phase_shift_is_ignored() -> void:
	_moveset.max_posture = 10.0
	_boss.get_node("%Health").take_damage(50.0)
	_boss.get_node("%Posture").add(50.0)
	assert_eq(_state(), BossStates.PHASE_SHIFT)


func test_death_defeats_the_encounter() -> void:
	_encounter.start()
	watch_signals(_encounter)
	_hit_attack.damage = 500.0
	_hit()
	assert_eq(_state(), BossStates.DEAD)
	assert_true(_encounter.is_defeated())
	assert_signal_emit_count(_encounter, "defeated", 1)
	assert_false(_boss.get_node("%LockOnPoint").is_in_group(Groups.LOCKABLE))
	assert_eq(_boss.collision_layer, 0)


func test_reset_returns_to_phase_1_and_resets_the_encounter() -> void:
	_encounter.start()
	_boss.global_position = Vector3(3.0, 0.0, 0.0)
	_boss.get_node("%Health").take_damage(60.0)
	_tick(10.0)
	assert_eq(_boss.phase, 2)
	_area.request_reset()
	assert_eq(_boss.phase, 1)
	assert_eq(_state(), BossStates.IDLE)
	assert_eq(_boss.global_position, Vector3.ZERO)
	assert_eq(_stats.health, 100.0)
	assert_eq(_encounter.status, BossEncounter.Status.INACTIVE)
	assert_eq(_boss.get_node("%Posture").posture, 0.0)


func test_phase_shift_can_happen_again_after_reset() -> void:
	_encounter.start()
	_boss.get_node("%Health").take_damage(60.0)
	_area.request_reset()
	_boss.get_node("%Health").take_damage(60.0)
	assert_eq(_state(), BossStates.PHASE_SHIFT)


func test_reset_after_victory_does_nothing() -> void:
	_encounter.start()
	_hit_attack.damage = 500.0
	_hit()
	_area.request_reset()
	assert_eq(_state(), BossStates.DEAD)
	assert_true(_encounter.is_defeated())


func _start_leap() -> BossLeapAttack:
	var leap: AttackData = _make_attack(AnimNames.BOSS_LEAP, 10.0, 4.0)
	leap.leap_height = 3.0
	var leap_node: BossLeapAttack = BossLeapAttack.new()
	leap_node.data = leap
	add_child_autofree(leap_node)
	_target.global_position = Vector3(0.0, 0.0, -8.0)
	_machine().transition_to(BossStates.ATTACK, {BossAttackState.MSG_ATTACK: leap_node})
	return leap_node


func test_leap_takes_off_toward_the_target_and_stops_on_impact() -> void:
	_start_leap()
	_tick(0.05)
	assert_eq(_boss.velocity.y, 0.0)
	_boss.get_events().takeoff()
	_tick(0.05)
	assert_gt(_boss.velocity.y, 0.0)
	assert_lt(_boss.velocity.z, 0.0)
	_boss.get_events().aoe_on()
	assert_true(_boss.get_node("%AoeHitbox").is_active())
	assert_eq(Vector2(_boss.velocity.x, _boss.velocity.z), Vector2.ZERO)
	_tick(0.05)
	assert_eq(Vector2(_boss.velocity.x, _boss.velocity.z), Vector2.ZERO)


func test_takeoff_does_nothing_for_an_attack_that_is_not_a_leap() -> void:
	_machine().transition_to(BossStates.ATTACK, {BossAttackState.MSG_ATTACK: _close_node})
	_boss.get_events().takeoff()
	assert_eq(_boss.velocity.y, 0.0)


func _name_first_attack(attack_name: String) -> void:
	_boss.get_node("StateMachine/Attack").get_child(0).name = attack_name


func test_attack_ids_are_the_names_of_the_boss_attack_children() -> void:
	_name_first_attack("Smash")
	assert_true(_boss.attack_ids().has("Smash"))
	assert_eq(_boss.attack_ids().size(), 4)


func test_find_attack_returns_the_data_of_the_named_child() -> void:
	_name_first_attack("Smash")
	var state: BossAttackState = _boss.get_node("StateMachine/Attack")
	assert_eq(state.find_attack("Smash").data, _close)
	assert_null(state.find_attack("Missing"))


func test_force_attack_enters_the_attack_state_from_any_state() -> void:
	_name_first_attack("Smash")
	assert_true(_boss.force_attack(&"Smash"))
	assert_eq(_state(), BossStates.ATTACK)


func test_force_attack_refuses_an_unknown_id() -> void:
	assert_false(_boss.force_attack(&"Missing"))
	assert_eq(_state(), BossStates.IDLE)


func test_force_attack_refuses_a_dead_boss() -> void:
	_name_first_attack("Smash")
	_boss.kill()
	assert_false(_boss.force_attack(&"Smash"))


func test_kill_defeats_the_encounter() -> void:
	_encounter.start()
	_boss.kill()
	assert_true(_encounter.is_defeated())


func _playing() -> String:
	return (_boss.get_node("%Model").get_node("%AnimationPlayer") as AnimationPlayer).current_animation


func test_follow_through_plays_to_its_end_before_idle() -> void:
	_boss.get_node("StateMachine/Recover").recover_time = 100.0
	_machine().transition_to(BossStates.ATTACK, {BossAttackState.MSG_ATTACK: _close_node})
	_boss.get_events().recovery_start()
	assert_eq(_state(), BossStates.RECOVER)
	assert_eq(_playing(), String(AnimNames.BOSS_OVERHEAD))
	_tick(0.05)
	assert_eq(_playing(), String(AnimNames.BOSS_OVERHEAD))
	_tick(10.0)
	assert_eq(_playing(), String(AnimNames.IDLE))
	assert_eq(_state(), BossStates.RECOVER)


func test_recover_lasts_until_the_follow_through_ends() -> void:
	_boss.get_node("StateMachine/Recover").recover_time = 0.0
	_machine().transition_to(BossStates.ATTACK, {BossAttackState.MSG_ATTACK: _close_node})
	_boss.get_events().recovery_start()
	_tick(0.05)
	assert_eq(_state(), BossStates.RECOVER)
	_tick(10.0)
	assert_eq(_state(), BossStates.CHASE)


func test_chase_in_range_attacks_without_starting_to_walk() -> void:
	_encounter.start()
	_target.global_position = Vector3(2.0, 0.0, 0.0)
	_go(BossStates.CHASE)
	assert_ne(_playing(), String(AnimNames.JOG))
	_tick()
	assert_eq(_state(), BossStates.ATTACK)


func test_chase_out_of_range_walks() -> void:
	_encounter.start()
	_target.global_position = Vector3(30.0, 0.0, 0.0)
	_go(BossStates.CHASE)
	_tick()
	assert_eq(_playing(), String(AnimNames.JOG))


func test_standing_states_stop_the_chase_speed() -> void:
	_encounter.start()
	_target.global_position = Vector3(2.0, 0.0, 0.0)
	for state: StringName in [BossStates.ATTACK, BossStates.POSTURE_BREAK, BossStates.PHASE_SHIFT]:
		_boss.move_forward(3.0, 0.1)
		_machine().transition_to(state, {BossAttackState.MSG_ATTACK: _close_node})
		assert_eq(Vector2(_boss.velocity.x, _boss.velocity.z).length(), 0.0, String(state))


func _player_target(at: Vector3) -> Player:
	var player: Player = (load("uid://bxgqkkryaqyqx") as PackedScene).instantiate() as Player
	player.stats = CharacterStats.new()
	player.area_state = _area
	for path: String in ["%Stamina", "%Health"]:
		var component: Node = player.get_node(path)
		component.stats = player.stats
		component.area_state = _area
	add_child_autofree(player)
	player.global_position = at
	_boss.target = player
	return player


func test_boss_stands_still_when_the_player_is_dead() -> void:
	var player: Player = _player_target(Vector3(2.0, 0.0, 0.0))
	_encounter.start()
	_machine().transition_to(BossStates.CHASE)
	_boss.move_forward(3.0, 0.1)
	player.kill()
	_machine().physics_update(0.1)
	_machine().physics_update(0.1)
	assert_eq(_state(), BossStates.IDLE)
	assert_eq(_boss.velocity, Vector3.ZERO)


func test_boss_fights_again_after_the_area_reset() -> void:
	var player: Player = _player_target(Vector3(2.0, 0.0, 0.0))
	_encounter.start()
	player.kill()
	_area.request_reset()
	_encounter.start()
	_machine().physics_update(0.1)
	assert_eq(_state(), BossStates.CHASE)


func test_crowded_boss_chooses_the_shove_once() -> void:
	_close_node.when_crowded = true
	assert_null(_boss.choose_attack(2.0))
	_boss.get_node("%CrowdTimer").tick(1.0, 60.0)
	assert_eq(_boss.choose_attack(2.0), _close_node)
	assert_null(_boss.choose_attack(2.0))


func test_broken_guard_in_reach_is_punished_at_once() -> void:
	var player: Player = _player_target(Vector3(2.0, 0.0, 0.0))
	_close_node.data = _p2_close
	_close_node.punishes_guard_break = true
	_encounter.start()
	_machine().transition_to(BossStates.RECOVER)
	player.state_machine.transition_to(PlayerStates.GUARD_BREAK)
	_boss._physics_process(0.25)
	assert_eq(_state(), BossStates.ATTACK)


func test_waits_for_a_player_on_the_ground_to_stand_up() -> void:
	var player: Player = _player_target(Vector3(1.5, 0.0, 0.0))
	_encounter.start()
	player.state_machine.transition_to(PlayerStates.KNOCKDOWN)
	_machine().transition_to(BossStates.CHASE)
	_machine().physics_update(0.1)
	assert_eq(_state(), BossStates.CHASE)
	assert_eq(_boss.velocity, Vector3.ZERO)
	player.state_machine.transition_to(PlayerStates.IDLE)
	_machine().physics_update(0.1)
	assert_eq(_state(), BossStates.ATTACK)


func test_crowded_boss_alternates_its_answers() -> void:
	var other: BossAttack = _boss.get_node("StateMachine/Attack").get_child(2) as BossAttack
	for answer: BossAttack in [_close_node, other]:
		answer.when_crowded = true
		answer.phases = BossAttack.PHASE_1
	var last: BossAttack = null
	for i: int in 6:
		_boss.get_node("%CrowdTimer").tick(1.0, 60.0)
		var answer: BossAttack = _boss.choose_attack(2.0)
		assert_not_null(answer)
		assert_ne(answer, last)
		last = answer


func _begin_grab() -> BossGrabAttack:
	var grab: BossGrabAttack = BossGrabAttack.new()
	grab.data = _make_attack(AnimNames.BOSS_GRAB, 3.0, 0.0)
	grab.slam = _make_attack(&"", 0.0, 0.0)
	_boss.get_node("StateMachine/Attack").add_child(grab)
	_machine().transition_to(BossStates.ATTACK, {BossAttackState.MSG_ATTACK: grab})
	return grab


func test_grab_throws_only_a_caught_player() -> void:
	var player: Player = _player_target(Vector3(1.5, 0.0, 0.0))
	_begin_grab()
	_machine().physics_update(0.1)
	var animations: AnimationPlayer = _boss.get_node("%Model/%AnimationPlayer")
	assert_eq(animations.assigned_animation, AnimNames.BOSS_GRAB)
	player.state_machine.transition_to(PlayerStates.GRABBED, {PlayerStates.KEY_ATTACKER: _boss})
	_machine().physics_update(0.1)
	assert_eq(animations.assigned_animation, AnimNames.BOSS_GRAB_THROW)
	_boss.get_events().aoe_on()
	assert_false(player.hurtbox.invulnerable, "The slam must reach the player.")
	assert_true((_boss.get_node("%AoeHitbox") as Hitbox).is_active())
