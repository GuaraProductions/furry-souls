extends GutBaseTest

const ENEMY_SCENE: PackedScene = preload("uid://d3gui7ssa02pr")

var _enemy: EnemyBasic
var _target: Node3D
var _stats: CharacterStats
var _area: AreaState
var _attack: AttackData


func before_each() -> void:
	_stats = CharacterStats.new()
	_stats.max_health = 60.0
	_area = AreaState.new()
	_target = Node3D.new()
	add_child_autofree(_target)
	_target.global_position = Vector3(20.0, 0.0, 0.0)
	_attack = AttackData.new()
	_attack.damage = 20.0
	_attack.stagger_time = 0.4
	_enemy = ENEMY_SCENE.instantiate()
	_enemy.stats = _stats
	_enemy.area_state = _area
	_enemy.target = _target
	_enemy.rng_seed = 7
	var health: HealthComponent = _enemy.get_node("%Health")
	health.stats = _stats
	health.area_state = _area
	add_child_autofree(_enemy)


func test_root_stats_reach_health_so_enemies_do_not_share() -> void:
	var other_stats: CharacterStats = CharacterStats.new()
	other_stats.max_health = 60.0
	var other: EnemyBasic = ENEMY_SCENE.instantiate()
	other.stats = other_stats
	other.area_state = _area
	other.target = _target
	add_child_autofree(other)
	var other_health: HealthComponent = other.get_node("%Health")
	assert_same(other_health.stats, other_stats)
	other_health.take_damage(25.0)
	assert_eq(other_stats.health, 35.0)
	assert_eq(_stats.health, 60.0)


func test_root_stats_reach_health_bar() -> void:
	var bar: WorldHealthBar = _enemy.get_node("%HealthBar")
	assert_same(bar.stats, _stats)
	assert_false(bar.visible)
	_hit()
	assert_true(bar.visible)


func _machine() -> StateMachine:
	return _enemy.get_node("%StateMachine")


func _state() -> StringName:
	return _machine().current_name()


func _tick(delta: float = 0.1) -> void:
	_machine().physics_update(delta)


func _hit() -> void:
	var hurtbox: Hurtbox = _enemy.get_node("%Hurtbox")
	hurtbox.receive_hit(_attack, _target)


func _events() -> AnimationEvents:
	return _enemy.get_events()


func _attack_state() -> EnemyAttackState:
	return _enemy.get_node("%Attack")


func test_choose_attack_close_picks_all_close_attacks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var seen: Dictionary[EnemyAttack, bool] = {}
	for i: int in 60:
		var chosen: EnemyAttack = _attack_state().choose_attack(1.0, rng)
		assert_not_null(chosen)
		seen[chosen] = true
	assert_eq(seen.size(), 3)


func test_choose_attack_far_is_null() -> void:
	var rng := RandomNumberGenerator.new()
	assert_null(_attack_state().choose_attack(5.0, rng))


func test_choose_attack_is_deterministic_with_seed() -> void:
	var rng_a := RandomNumberGenerator.new()
	var rng_b := RandomNumberGenerator.new()
	rng_a.seed = 99
	rng_b.seed = 99
	for i: int in 10:
		assert_eq(_attack_state().choose_attack(1.0, rng_a),
				_attack_state().choose_attack(1.0, rng_b))


func test_starts_idle_and_stays_idle_when_far() -> void:
	_tick()
	assert_eq(_state(), EnemyBasicStates.IDLE)


func test_idle_to_chase_when_target_in_range() -> void:
	_target.global_position = Vector3(5.0, 0.0, 0.0)
	_tick()
	assert_eq(_state(), EnemyBasicStates.CHASE)


func test_chase_to_attack_when_in_reach() -> void:
	_target.global_position = Vector3(5.0, 0.0, 0.0)
	_tick()
	_target.global_position = Vector3(1.5, 0.0, 0.0)
	_tick()
	assert_eq(_state(), EnemyBasicStates.ATTACK)


func test_attack_to_recover_to_chase() -> void:
	_target.global_position = Vector3(1.5, 0.0, 0.0)
	_machine().transition_to(EnemyBasicStates.CHASE)
	_tick()
	assert_eq(_state(), EnemyBasicStates.ATTACK)
	_events().hitbox_on()
	assert_true(_enemy.get_node("%Hitbox").is_active())
	_events().action_end()
	assert_eq(_state(), EnemyBasicStates.RECOVER)
	assert_false(_enemy.get_node("%Hitbox").is_active())
	_tick(5.0)
	assert_eq(_state(), EnemyBasicStates.CHASE)


func test_recover_time_comes_from_the_recover_state() -> void:
	var recover: EnemyRecoverState = _enemy.get_node("StateMachine/Recover")
	recover.recover_time = 0.3
	_machine().transition_to(EnemyBasicStates.RECOVER)
	_tick(0.2)
	assert_eq(_state(), EnemyBasicStates.RECOVER)
	_tick(0.2)
	assert_eq(_state(), EnemyBasicStates.CHASE)


func test_hit_during_attack_keeps_state_and_lowers_health() -> void:
	_target.global_position = Vector3(1.5, 0.0, 0.0)
	_machine().transition_to(EnemyBasicStates.ATTACK)
	_hit()
	assert_eq(_state(), EnemyBasicStates.ATTACK)
	assert_eq(_stats.health, 40.0)


func test_hit_in_chase_goes_to_hit_then_chase() -> void:
	_machine().transition_to(EnemyBasicStates.CHASE)
	_hit()
	assert_eq(_state(), EnemyBasicStates.HIT)
	assert_eq(_stats.health, 40.0)
	_tick(0.5)
	assert_eq(_state(), EnemyBasicStates.CHASE)


func test_death_removes_lock_point_and_emits_once() -> void:
	watch_signals(_enemy)
	_attack.damage = 100.0
	_hit()
	_hit()
	assert_eq(_state(), EnemyBasicStates.DEAD)
	assert_false(_enemy.get_node("%LockOnPoint").is_in_group(Groups.LOCKABLE))
	assert_signal_emit_count(_enemy, "died", 1)
	assert_eq(_enemy.collision_layer, 0)


func test_reset_restores_enemy() -> void:
	var start: Vector3 = _enemy.global_position
	_machine().transition_to(EnemyBasicStates.CHASE)
	_enemy.global_position = Vector3(3.0, 0.0, 3.0)
	_attack.damage = 100.0
	_hit()
	assert_eq(_state(), EnemyBasicStates.DEAD)
	_area.request_reset()
	assert_eq(_state(), EnemyBasicStates.IDLE)
	assert_eq(_enemy.global_position, start)
	assert_true(_enemy.get_node("%LockOnPoint").is_in_group(Groups.LOCKABLE))
	assert_eq(_stats.health, 60.0)
	assert_eq(_enemy.collision_layer, PhysicsLayers.ENEMY_BODY)


func test_kill_makes_the_enemy_die_once() -> void:
	watch_signals(_enemy)
	_enemy.kill()
	assert_eq(_state(), EnemyBasicStates.DEAD)
	_enemy.kill()
	assert_signal_emit_count(_enemy, "died", 1)


func test_dead_enemy_stops_physics() -> void:
	_attack.damage = 100.0
	_hit()
	assert_eq(_state(), EnemyBasicStates.DEAD)
	assert_false(_enemy.is_physics_processing())


func test_kill_hides_the_enemy() -> void:
	_enemy.kill()
	assert_false(_enemy.visible)
	assert_false(_enemy.is_physics_processing())


func test_reset_after_kill_shows_enemy_and_restarts_physics() -> void:
	_enemy.kill()
	_area.request_reset()
	assert_true(_enemy.visible)
	assert_true(_enemy.is_physics_processing())


func test_idle_ignores_target_outside_influence() -> void:
	_enemy.influence_radius = 4.0
	_target.global_position = Vector3(5.0, 0.0, 0.0)
	_tick()
	assert_eq(_state(), EnemyBasicStates.IDLE)


func test_chase_to_return_when_target_leaves_influence() -> void:
	_enemy.influence_radius = 8.0
	_target.global_position = Vector3(5.0, 0.0, 0.0)
	_tick()
	assert_eq(_state(), EnemyBasicStates.CHASE)
	_target.global_position = Vector3(9.0, 0.0, 0.0)
	_tick()
	assert_eq(_state(), EnemyBasicStates.RETURN)


func test_return_to_idle_at_home() -> void:
	_enemy.global_position = Vector3(3.0, 0.0, 0.0)
	_machine().transition_to(EnemyBasicStates.RETURN)
	_tick()
	assert_eq(_state(), EnemyBasicStates.RETURN)
	_enemy.global_position = Vector3(0.1, 0.0, 0.0)
	_tick()
	assert_eq(_state(), EnemyBasicStates.IDLE)


func test_return_to_chase_when_target_comes_back() -> void:
	_enemy.influence_radius = 8.0
	_enemy.global_position = Vector3(3.0, 0.0, 0.0)
	_machine().transition_to(EnemyBasicStates.RETURN)
	_target.global_position = Vector3(6.0, 0.0, 0.0)
	_tick()
	assert_eq(_state(), EnemyBasicStates.CHASE)


func _playing() -> String:
	return (_enemy.get_node("%Model").get_node("%AnimationPlayer") as AnimationPlayer).current_animation


func test_follow_through_plays_to_its_end_before_idle() -> void:
	_enemy.get_node("StateMachine/Recover").recover_time = 100.0
	_machine().transition_to(EnemyBasicStates.ATTACK, {EnemyAttackState.MSG_ATTACK: _enemy.get_node("StateMachine/Attack/AttackA")})
	_enemy.get_events().recovery_start()
	assert_eq(_state(), EnemyBasicStates.RECOVER)
	assert_eq(_playing(), String(AnimNames.ENEMY_ATTACK_A))
	_tick(0.05)
	assert_eq(_playing(), String(AnimNames.ENEMY_ATTACK_A))
	_tick(10.0)
	assert_eq(_playing(), String(AnimNames.IDLE))
	assert_eq(_state(), EnemyBasicStates.RECOVER)


func test_recover_lasts_until_the_follow_through_ends() -> void:
	_enemy.get_node("StateMachine/Recover").recover_time = 0.0
	_machine().transition_to(EnemyBasicStates.ATTACK, {EnemyAttackState.MSG_ATTACK: _enemy.get_node("StateMachine/Attack/AttackA")})
	_enemy.get_events().recovery_start()
	_tick(0.05)
	assert_eq(_state(), EnemyBasicStates.RECOVER)
	_tick(10.0)
	assert_eq(_state(), EnemyBasicStates.CHASE)


func test_hit_in_the_follow_through_staggers() -> void:
	_machine().transition_to(EnemyBasicStates.ATTACK,
			{EnemyAttackState.MSG_ATTACK: _enemy.get_node("StateMachine/Attack/AttackA")})
	_events().recovery_start()
	_hit()
	assert_eq(_state(), EnemyBasicStates.HIT)


func test_chase_in_range_attacks_without_starting_to_walk() -> void:
	_target.global_position = Vector3(1.5, 0.0, 0.0)
	_machine().transition_to(EnemyBasicStates.CHASE)
	assert_ne(_playing(), String(AnimNames.JOG))
	_tick()
	assert_eq(_state(), EnemyBasicStates.ATTACK)


func test_chase_out_of_range_walks() -> void:
	_target.global_position = Vector3(5.0, 0.0, 0.0)
	_machine().transition_to(EnemyBasicStates.CHASE)
	_tick()
	assert_eq(_playing(), String(AnimNames.JOG))


func _flat_speed() -> float:
	return Vector2(_enemy.velocity.x, _enemy.velocity.z).length()


func test_attack_stops_the_chase_speed() -> void:
	_target.global_position = Vector3(1.5, 0.0, 0.0)
	_enemy.move_forward(3.0, 0.1)
	_machine().transition_to(EnemyBasicStates.CHASE)
	_tick()
	assert_eq(_state(), EnemyBasicStates.ATTACK)
	assert_eq(_flat_speed(), 0.0)


func test_hit_stops_the_chase_speed() -> void:
	_target.global_position = Vector3(5.0, 0.0, 0.0)
	_machine().transition_to(EnemyBasicStates.CHASE)
	_tick()
	assert_gt(_flat_speed(), 0.0)
	_hit()
	assert_eq(_state(), EnemyBasicStates.HIT)
	assert_eq(_flat_speed(), 0.0)


func test_heavy_hit_interrupts_the_attack() -> void:
	_target.global_position = Vector3(1.5, 0.0, 0.0)
	_machine().transition_to(EnemyBasicStates.ATTACK)
	assert_eq(_state(), EnemyBasicStates.ATTACK)
	_events().hitbox_on()
	_attack.interrupts = true
	_hit()
	assert_eq(_state(), EnemyBasicStates.HIT)
	assert_false(_enemy.get_node("%Hitbox").is_active())


func test_light_hit_only_flinches_during_the_attack() -> void:
	_target.global_position = Vector3(1.5, 0.0, 0.0)
	_machine().transition_to(EnemyBasicStates.ATTACK)
	assert_eq(_state(), EnemyBasicStates.ATTACK)
	_hit()
	assert_eq(_state(), EnemyBasicStates.ATTACK)
	assert_true(_enemy.get_model().is_flinching())


func test_hit_reaction_lasts_as_long_as_the_stagger() -> void:
	_attack.stagger_time = 0.8
	_hit()
	assert_almost_eq(_enemy.get_model().time_left(), 0.8, 0.02)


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
	_enemy.target = player
	return player


func test_dead_player_ends_the_fight_after_the_current_attack() -> void:
	var player: Player = _player_target(Vector3(1.5, 0.0, 0.0))
	_machine().transition_to(EnemyBasicStates.ATTACK)
	player.kill()
	_tick()
	assert_eq(_state(), EnemyBasicStates.ATTACK)
	_machine().transition_to(EnemyBasicStates.CHASE)
	_tick()
	assert_eq(_state(), EnemyBasicStates.RETURN)
	_tick()
	_tick()
	assert_eq(_state(), EnemyBasicStates.IDLE)


func test_enemy_fights_again_after_the_area_reset() -> void:
	var player: Player = _player_target(Vector3(1.5, 0.0, 0.0))
	player.kill()
	_tick()
	assert_eq(_state(), EnemyBasicStates.IDLE)
	_area.request_reset()
	_tick()
	assert_eq(_state(), EnemyBasicStates.CHASE)


func test_crowded_enemy_chooses_the_shove_once() -> void:
	assert_false(_enemy.choose_attack(1.0).when_crowded)
	_enemy.get_node("%CrowdTimer").tick(1.0, 60.0)
	assert_true(_enemy.choose_attack(1.0).when_crowded)
	assert_false(_enemy.choose_attack(1.0).when_crowded)


func test_crowded_enemy_uses_other_attacks_out_of_shove_range() -> void:
	_enemy.get_node("%CrowdTimer").tick(1.0, 60.0)
	assert_false(_enemy.choose_attack(2.2).when_crowded)


func _break_guard(player: Player) -> void:
	player.state_machine.transition_to(PlayerStates.GUARD_BREAK)


func test_broken_guard_in_reach_is_punished_at_once() -> void:
	_break_guard(_player_target(Vector3(1.5, 0.0, 0.0)))
	_machine().transition_to(EnemyBasicStates.RECOVER)
	_enemy._physics_process(0.1)
	assert_eq(_state(), EnemyBasicStates.RECOVER, "The blade finishes its cut first.")
	_enemy._physics_process(0.15)
	assert_eq(_state(), EnemyBasicStates.ATTACK)


func test_broken_guard_out_of_reach_is_not_punished() -> void:
	_break_guard(_player_target(Vector3(4.0, 0.0, 0.0)))
	_machine().transition_to(EnemyBasicStates.RECOVER)
	_enemy._physics_process(0.3)
	assert_eq(_state(), EnemyBasicStates.RECOVER)


func test_staggered_enemy_does_not_punish() -> void:
	_break_guard(_player_target(Vector3(1.5, 0.0, 0.0)))
	_machine().transition_to(EnemyBasicStates.HIT)
	_enemy._physics_process(0.3)
	assert_eq(_state(), EnemyBasicStates.HIT)


func test_punish_uses_another_attack_than_the_last_one_and_must_land_in_time() -> void:
	var first: EnemyAttack = _attack_state().choose_punish(1.5, 1.0)
	_machine().transition_to(EnemyBasicStates.ATTACK, {EnemyAttackState.MSG_ATTACK: first})
	var second: EnemyAttack = _attack_state().choose_punish(1.5, 1.0)
	assert_not_null(second)
	assert_ne(second, first)
	assert_null(_attack_state().choose_punish(1.5, 0.1))


func test_waits_for_a_player_on_the_ground_to_stand_up() -> void:
	var player: Player = _player_target(Vector3(1.5, 0.0, 0.0))
	player.state_machine.transition_to(PlayerStates.KNOCKDOWN)
	_machine().transition_to(EnemyBasicStates.CHASE)
	_machine().physics_update(0.1)
	assert_eq(_state(), EnemyBasicStates.CHASE)
	assert_eq(_enemy.velocity, Vector3.ZERO)
	player.state_machine.transition_to(PlayerStates.IDLE)
	_machine().physics_update(0.1)
	assert_eq(_state(), EnemyBasicStates.ATTACK)


func test_enemy_keeps_its_damage_on_the_way_home() -> void:
	_stats.health = 20.0
	_enemy.global_position = Vector3(8.0, 0.0, 0.0)
	_target.global_position = Vector3(50.0, 0.0, 0.0)
	_machine().transition_to(EnemyBasicStates.RETURN)
	for i: int in 10:
		_machine().physics_update(0.1)
	assert_eq(_state(), EnemyBasicStates.RETURN)
	assert_eq(_stats.health, 20.0)


func test_enemy_is_healed_when_it_gets_home() -> void:
	_stats.health = 20.0
	_target.global_position = Vector3(50.0, 0.0, 0.0)
	_machine().transition_to(EnemyBasicStates.RETURN)
	_enemy.global_position = _enemy.home_position()
	_machine().physics_update(0.1)
	assert_eq(_state(), EnemyBasicStates.IDLE)
	assert_eq(_stats.health, _stats.max_health)
