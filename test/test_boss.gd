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
var _hit_attack: AttackData


func _make_attack(anim: StringName, reach: float, min_reach: float) -> AttackData:
	var attack: AttackData = AttackData.new()
	attack.animation = anim
	attack.reach = reach
	attack.min_reach = min_reach
	return attack


func before_each() -> void:
	_stats = CharacterStats.new()
	_stats.max_health = 100.0
	_area = AreaState.new()
	_encounter = BossEncounter.new()
	_close = _make_attack(AnimNames.BOSS_OVERHEAD, 3.0, 0.0)
	_gap = _make_attack(AnimNames.BOSS_DASH, 9.0, 4.0)
	_p2_close = _make_attack(AnimNames.BOSS_HOOK, 3.0, 0.0)
	_moveset = BossMoveset.new()
	_moveset.phase_1 = [_close, _gap] as Array[AttackData]
	_moveset.phase_2 = [_p2_close] as Array[AttackData]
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
		assert_eq(_boss.choose_attack(2.0), _close)


func test_choose_attack_mid_range_picks_only_gap_closer() -> void:
	for i: int in 10:
		assert_eq(_boss.choose_attack(6.0), _gap)


func test_choose_attack_picks_from_the_current_phase() -> void:
	_boss.phase = 2
	assert_eq(_boss.choose_attack(2.0), _p2_close)
	assert_null(_boss.choose_attack(6.0))


func test_choose_attack_returns_null_when_nothing_is_in_range() -> void:
	assert_null(_boss.choose_attack(3.5))
	assert_null(_boss.choose_attack(12.0))


func test_choose_attack_uses_both_when_both_are_in_range() -> void:
	_close.reach = 9.0
	_close.min_reach = 4.0
	var seen: Dictionary[AttackData, bool] = {}
	for i: int in 40:
		seen[_boss.choose_attack(6.0)] = true
	assert_eq(seen.size(), 2)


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


func test_single_hit_does_not_change_state() -> void:
	_go(BossStates.CHASE)
	_hit()
	assert_eq(_state(), BossStates.CHASE)
	_machine().transition_to(BossStates.ATTACK, {BossAttackState.MSG_ATTACK: _close})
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
