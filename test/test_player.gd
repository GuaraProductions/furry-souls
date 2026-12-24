extends GutBaseTest

const PLAYER_SCENE: String = "uid://bxgqkkryaqyqx"

var _player: Player
var _stats: CharacterStats
var _area: AreaState
var _events: AnimationEvents
var _controls: PlayerControls
var _attacker: Node3D


func before_each() -> void:
	_stats = CharacterStats.new()
	_area = AreaState.new()
	_player = (load(PLAYER_SCENE) as PackedScene).instantiate() as Player
	_player.stats = _stats
	_player.area_state = _area
	for path: String in ["%Stamina", "%Health"]:
		var component: Node = _player.get_node(path)
		component.stats = _stats
		component.area_state = _area
	add_child_autofree(_player)
	_controls = _player.controls
	_events = _player.model.get_events()
	_attacker = Node3D.new()
	add_child_autofree(_attacker)
	_attacker.global_position = Vector3(0.0, 0.0, -2.0)


func after_each() -> void:
	Input.action_release(_controls.move_forward)


func _state() -> StringName:
	return _player.state_machine.current_name()


func _press(action: StringName, pressed: bool = true) -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = pressed
	_player._unhandled_input(event)


func _click(shift: bool) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.shift_pressed = shift
	_player._unhandled_input(event)


func _attack(damage: float = 15.0) -> AttackData:
	var attack: AttackData = AttackData.new()
	attack.damage = damage
	return attack


func _hit(damage: float = 15.0) -> void:
	_player.hurtbox.receive_hit(_attack(damage), _attacker)


func _current_attack() -> AttackData:
	return (_player.state_machine.current as AttackState).current_attack()


func _start_sprint() -> void:
	Input.action_press(_controls.move_forward)
	_press(_controls.dodge_run)
	_player.input_state.dodge_time = _player.sprint_hold_time + 0.1
	_player.state_machine.physics_update(0.016)


func test_setup() -> void:
	assert_true(_player.is_in_group(Groups.PLAYER))
	assert_eq(_state(), PlayerStates.IDLE)
	assert_eq(_player.hitbox.get_parent(), _player.model.get_weapon_socket())
	assert_eq(_player.hitbox.collision_mask, PhysicsLayers.ENEMY_HURTBOX)
	assert_eq(_player.hurtbox.collision_layer, PhysicsLayers.PLAYER_HURTBOX)


func test_no_action_at_zero_stamina() -> void:
	_stats.stamina = 0.0
	_press(_controls.attack_light)
	assert_eq(_state(), PlayerStates.IDLE)
	_press(_controls.dodge_run)
	_press(_controls.dodge_run, false)
	assert_eq(_state(), PlayerStates.IDLE)


func test_action_with_low_stamina_still_happens() -> void:
	_stats.stamina = 0.1
	_press(_controls.attack_light)
	assert_eq(_state(), PlayerStates.LIGHT_ATTACK)
	assert_eq(_stats.stamina, 0.0)


func test_roll_spends_stamina_and_has_iframes_only_between_events() -> void:
	_press(_controls.dodge_run)
	_press(_controls.dodge_run, false)
	assert_eq(_state(), PlayerStates.ROLL)
	assert_eq(_stats.stamina, _stats.max_stamina - _stats.roll_cost)
	assert_false(_player.hurtbox.invulnerable)
	_events.iframes_on()
	assert_true(_player.hurtbox.invulnerable)
	_events.iframes_off()
	assert_false(_player.hurtbox.invulnerable)
	_events.action_end()
	assert_eq(_state(), PlayerStates.IDLE)


func test_hold_dodge_with_move_input_sprints() -> void:
	Input.action_press(_controls.move_forward)
	_press(_controls.dodge_run)
	_player.input_state.dodge_time = _player.sprint_hold_time + 0.1
	_player.state_machine.physics_update(0.016)
	assert_eq(_state(), PlayerStates.SPRINT)
	_press(_controls.dodge_run, false)
	_player.state_machine.physics_update(0.016)
	assert_eq(_state(), PlayerStates.JOG)


func test_light_attack_chains_three_hits_then_loops() -> void:
	_press(_controls.attack_light)
	assert_eq(_state(), PlayerStates.LIGHT_ATTACK)
	assert_eq(_current_attack().animation, AnimNames.ATTACK_LIGHT_1)
	var expected: Array[StringName] = [AnimNames.ATTACK_LIGHT_2, AnimNames.ATTACK_LIGHT_3, AnimNames.ATTACK_LIGHT_1]
	for anim: StringName in expected:
		_press(_controls.attack_light)
		_events.action_end()
		assert_eq(_state(), PlayerStates.LIGHT_ATTACK)
		assert_eq(_current_attack().animation, anim)


func test_heavy_attack_chains_through_buffered_press() -> void:
	_press(_controls.attack_heavy)
	assert_eq(_current_attack().animation, AnimNames.ATTACK_HEAVY)
	_press(_controls.attack_heavy)
	_events.action_end()
	assert_eq(_state(), PlayerStates.HEAVY_ATTACK)
	assert_eq(_current_attack().animation, AnimNames.ATTACK_HEAVY_2)


func test_light_after_heavy_starts_the_light_chain() -> void:
	_press(_controls.attack_heavy)
	_press(_controls.attack_light)
	_events.action_end()
	assert_eq(_current_attack().animation, AnimNames.ATTACK_LIGHT_1)


func test_light_from_sprint_plays_sprint_attack_then_chain_starts() -> void:
	_start_sprint()
	_press(_controls.attack_light)
	assert_eq(_state(), PlayerStates.LIGHT_ATTACK)
	assert_eq(_current_attack().animation, AnimNames.ATTACK_SPRINT_LIGHT)
	_press(_controls.attack_light)
	_events.action_end()
	assert_eq(_current_attack().animation, AnimNames.ATTACK_LIGHT_1)


func test_heavy_from_sprint_leaps_and_hits_the_area_on_landing() -> void:
	_start_sprint()
	_press(_controls.attack_heavy)
	assert_eq(_current_attack().animation, AnimNames.ATTACK_SPRINT_HEAVY)
	_events.takeoff()
	_player._physics_process(0.016)
	assert_gt(_player.velocity.y, 0.0)
	assert_lt(_player.velocity.dot(_player.global_basis.z), 0.0, "moves forward (-Z)")
	assert_false(_player.aoe_hitbox.is_active())
	_events.aoe_on()
	assert_true(_player.aoe_hitbox.is_active())
	_events.aoe_off()
	assert_false(_player.aoe_hitbox.is_active())


func test_hit_during_leap_restores_gravity_and_area_hitbox() -> void:
	_start_sprint()
	_press(_controls.attack_heavy)
	_events.takeoff()
	_hit()
	assert_eq(_state(), PlayerStates.HIT)
	assert_eq(_player._air_gravity, _player._gravity)
	assert_false(_player.aoe_hitbox.is_active())


func test_light_attack_without_buffered_press_ends_in_idle() -> void:
	_press(_controls.attack_light)
	_events.action_end()
	assert_eq(_state(), PlayerStates.IDLE)


func test_attack_hitbox_follows_animation_events() -> void:
	_press(_controls.attack_light)
	_events.hitbox_on()
	assert_true(_player.hitbox.is_active())
	_events.hitbox_off()
	assert_false(_player.hitbox.is_active())


func test_heavy_needs_shift() -> void:
	_click(false)
	assert_eq(_state(), PlayerStates.LIGHT_ATTACK)
	_events.action_end()
	_events.action_end()
	var light_cost: float = _stats.max_stamina - _stats.stamina
	_click(true)
	assert_eq(_state(), PlayerStates.HEAVY_ATTACK)
	assert_eq(_stats.max_stamina - _stats.stamina, light_cost + _current_attack().stamina_cost)


func test_block_sets_flags_and_releases() -> void:
	_press(_controls.block)
	assert_eq(_state(), PlayerStates.BLOCK)
	assert_true(_player.hurtbox.blocking)
	assert_eq(_player.stamina.regen_multiplier, 0.5)
	_press(_controls.block, false)
	_player.state_machine.physics_update(0.016)
	assert_eq(_state(), PlayerStates.IDLE)
	assert_false(_player.hurtbox.blocking)
	assert_eq(_player.stamina.regen_multiplier, 1.0)


func test_blocked_hit_spends_stamina() -> void:
	_press(_controls.block)
	_hit(30.0)
	assert_eq(_state(), PlayerStates.BLOCK_HIT)
	assert_eq(_stats.stamina, _stats.max_stamina - 30.0)
	assert_eq(_stats.health, _stats.max_health)
	_events.action_end()
	assert_eq(_state(), PlayerStates.IDLE)


func test_blocked_hit_with_no_stamina_left_breaks_the_guard() -> void:
	_press(_controls.block)
	_stats.stamina = 10.0
	_hit(30.0)
	assert_eq(_state(), PlayerStates.GUARD_BREAK)
	_press(_controls.attack_light)
	assert_eq(_state(), PlayerStates.GUARD_BREAK)
	_events.action_end()
	assert_eq(_state(), PlayerStates.IDLE)


func test_drink_heals_on_heal_point() -> void:
	_stats.health = 50.0
	_press(_controls.use_flask)
	assert_eq(_state(), PlayerStates.DRINK)
	assert_eq(_stats.flask_charges, _stats.flask_max - 1)
	_events.heal_point()
	assert_eq(_stats.health, 50.0 + _stats.flask_heal)
	_events.action_end()
	assert_eq(_state(), PlayerStates.IDLE)


func test_no_drink_without_flask_charges() -> void:
	_stats.flask_charges = 0
	_press(_controls.use_flask)
	assert_eq(_state(), PlayerStates.IDLE)


func test_no_drink_at_full_health() -> void:
	_press(_controls.use_flask)
	assert_eq(_state(), PlayerStates.IDLE)
	assert_eq(_stats.flask_charges, _stats.flask_max)


func test_hit_interrupts_drink_without_healing() -> void:
	_stats.health = 50.0
	_press(_controls.use_flask)
	_hit(15.0)
	assert_eq(_state(), PlayerStates.HIT)
	var health_after_hit: float = _stats.health
	_events.heal_point()
	assert_eq(_stats.health, health_after_hit)
	assert_eq(_stats.flask_charges, _stats.flask_max - 1)


func test_hit_stagger_ends_after_stagger_time() -> void:
	_hit(15.0)
	assert_eq(_state(), PlayerStates.HIT)
	_player.state_machine.physics_update(0.2)
	assert_eq(_state(), PlayerStates.HIT)
	_player.state_machine.physics_update(0.3)
	assert_eq(_state(), PlayerStates.IDLE)


func test_death_emits_died_and_ignores_input() -> void:
	watch_signals(_player)
	_stats.health = 10.0
	_hit(15.0)
	assert_eq(_state(), PlayerStates.DEAD)
	assert_signal_emit_count(_player, "died", 1)
	_hit(15.0)
	assert_signal_emit_count(_player, "died", 1)
	_press(_controls.attack_light)
	assert_eq(_state(), PlayerStates.DEAD)


func test_kill_makes_the_player_die_once() -> void:
	watch_signals(_player)
	_player.kill()
	assert_eq(_state(), PlayerStates.DEAD)
	_player.kill()
	assert_signal_emit_count(_player, "died", 1)


func test_area_reset_returns_to_idle() -> void:
	_stats.health = 10.0
	_hit(15.0)
	assert_eq(_state(), PlayerStates.DEAD)
	_area.request_reset()
	assert_eq(_state(), PlayerStates.IDLE)
	assert_eq(_player.velocity, Vector3.ZERO)
	assert_eq(_stats.health, _stats.max_health)
	_press(_controls.attack_light)
	assert_eq(_state(), PlayerStates.LIGHT_ATTACK)


func test_knockdown_hit_knocks_down_with_iframes_then_stands_up() -> void:
	var attack: AttackData = _attack(15.0)
	attack.knockdown = true
	_player.hurtbox.receive_hit(attack, _attacker)
	assert_eq(_state(), PlayerStates.KNOCKDOWN)
	assert_true(_player.hurtbox.invulnerable)
	_press(_controls.attack_light)
	_events.action_end()
	assert_eq(_state(), PlayerStates.IDLE)
	assert_false(_player.hurtbox.invulnerable)


func _shake_after_hit(damage: float) -> float:
	_stats.health = _stats.max_health
	_player.camera._shake.trauma = 0.0
	_hit(damage)
	return _player.camera._shake.trauma


func test_hit_shake_grows_with_the_damage() -> void:
	var small: float = _shake_after_hit(10.0)
	var large: float = _shake_after_hit(30.0)
	assert_gt(small, 0.0)
	assert_almost_eq(large, small * 3.0, 0.001)


func test_hit_shake_has_a_limit() -> void:
	_player.combat_feel.hit_shake_limit = 0.5
	assert_eq(_shake_after_hit(95.0), 0.5)


func test_blocked_hit_does_not_shake() -> void:
	_player.hurtbox.blocking = true
	_hit(30.0)
	assert_false(_player.camera.is_processing())


func test_hit_by_area_shake_attack_does_not_add_a_hit_shake() -> void:
	var attack: AttackData = _attack(15.0)
	attack.camera_shake = 0.8
	attack.shake_radius = 15.0
	_player.hurtbox.receive_hit(attack, _attacker)
	assert_false(_player.camera.is_processing())


func test_feel_impact_near_shakes_the_camera() -> void:
	var attack: AttackData = _attack(15.0)
	attack.camera_shake = 0.8
	attack.shake_radius = 15.0
	_player.feel_impact(_player.global_position + Vector3(5.0, 0.0, 0.0), attack)
	assert_true(_player.camera.is_processing())


func test_feel_impact_far_does_not_shake() -> void:
	var attack: AttackData = _attack(15.0)
	attack.camera_shake = 0.8
	attack.shake_radius = 15.0
	_player.feel_impact(_player.global_position + Vector3(30.0, 0.0, 0.0), attack)
	assert_false(_player.camera.is_processing())


func test_recovery_runs_the_buffered_attack() -> void:
	_press(_controls.attack_light)
	_press(_controls.attack_light)
	assert_eq(_current_attack().animation, AnimNames.ATTACK_LIGHT_1)
	_events.recovery_start()
	assert_eq(_current_attack().animation, AnimNames.ATTACK_LIGHT_2)


func test_press_in_the_follow_through_acts_at_once() -> void:
	_press(_controls.attack_light)
	_events.recovery_start()
	assert_eq(_state(), PlayerStates.LIGHT_ATTACK)
	_press(_controls.attack_light)
	assert_eq(_current_attack().animation, AnimNames.ATTACK_LIGHT_2)
	_events.recovery_start()
	_press(_controls.dodge_run)
	_press(_controls.dodge_run, false)
	assert_eq(_state(), PlayerStates.ROLL)


func test_walking_cancels_the_follow_through_after_the_delay() -> void:
	(_player.state_machine.get_node("LightAttack") as AttackState).move_cancel_delay = 0.2
	Input.action_press(_controls.move_forward)
	_press(_controls.attack_light)
	_player.state_machine.physics_update(0.5)
	assert_eq(_state(), PlayerStates.LIGHT_ATTACK)
	_events.recovery_start()
	_player.state_machine.physics_update(0.1)
	assert_eq(_state(), PlayerStates.LIGHT_ATTACK)
	_player.state_machine.physics_update(0.15)
	assert_eq(_state(), PlayerStates.JOG)


func test_follow_through_without_input_ends_in_idle() -> void:
	_press(_controls.attack_light)
	_events.recovery_start()
	_player.state_machine.physics_update(0.3)
	assert_eq(_state(), PlayerStates.LIGHT_ATTACK)
	_events.action_end()
	assert_eq(_state(), PlayerStates.IDLE)


func test_landed_strike_shakes_the_camera_and_freezes_both_fighters() -> void:
	var enemy: Hurtbox = Hurtbox.new()
	enemy.owner_body = _attacker
	_attacker.add_child(enemy)
	var attack: AttackData = _attack()
	attack.hit_stop = 0.1
	attack.camera_shake = 0.3
	_player.hitbox.activate(attack)
	assert_false(_player.combat_feel.is_frozen())
	_player.hitbox.try_hit(enemy)
	assert_true(_player.combat_feel.is_frozen())
	assert_true(_player.camera.is_processing())


func test_frozen_player_keeps_the_buffered_press() -> void:
	_press(_controls.attack_light)
	_press(_controls.attack_light)
	_player.combat_feel.freeze(5.0)
	for i: int in 10:
		_player._physics_process(0.1)
	_events.recovery_start()
	assert_eq(_current_attack().animation, AnimNames.ATTACK_LIGHT_2)


func test_dodged_hit_does_not_freeze() -> void:
	_player.hurtbox.invulnerable = true
	_hit()
	assert_false(_player.combat_feel.is_frozen())


func test_dead_body_does_not_react_to_hits() -> void:
	watch_signals(_player.combat_feel)
	_hit(_stats.max_health)
	assert_eq(_state(), PlayerStates.DEAD)
	assert_signal_emit_count(_player.combat_feel, "hurt", 1, "The lethal hit still shows.")
	assert_signal_emit_count(_player.combat_feel, "shake_requested", 1)
	_hit()
	assert_signal_emit_count(_player.combat_feel, "hurt", 1)
	assert_signal_emit_count(_player.combat_feel, "shake_requested", 1)


func test_player_takes_hits_again_after_the_area_reset() -> void:
	_player.kill()
	_area.request_reset()
	_hit(10.0)
	assert_eq(_stats.health, _stats.max_health - 10.0)


func test_block_uses_the_block_cost_of_the_attack() -> void:
	_press(_controls.block)
	var shove: AttackData = _attack(8.0)
	shove.block_cost = 35.0
	_player.hurtbox.receive_hit(shove, _attacker)
	assert_eq(_stats.stamina, _stats.max_stamina - 35.0)
	assert_eq(_stats.health, _stats.max_health)


func test_hit_through_a_broken_guard_launches_away_from_the_attacker() -> void:
	_player.state_machine.transition_to(PlayerStates.GUARD_BREAK)
	_hit(15.0)
	assert_eq(_state(), PlayerStates.KNOCKDOWN)
	assert_true(_player.hurtbox.invulnerable)
	assert_gt(_player._launch_speed, 0.0)
	_player.state_machine.physics_update(0.016)
	assert_gt(_player.velocity.z, 0.0, "The attacker is at -Z.")
	_events.action_end()
	assert_eq(_state(), PlayerStates.IDLE)
	assert_eq(_player._air_gravity, _player._gravity)


func test_lethal_hit_through_a_broken_guard_kills() -> void:
	_player.state_machine.transition_to(PlayerStates.GUARD_BREAK)
	_hit(_stats.max_health)
	assert_eq(_state(), PlayerStates.DEAD)


func _grab() -> void:
	var touch: AttackData = _attack(0.0)
	touch.grabs = true
	_player.hurtbox.receive_hit(touch, _attacker)


## The hand of the boss lets the slam through, like BossGrabAttack does.
func _slam(damage: float) -> void:
	_player.hurtbox.invulnerable = false
	_hit(damage)


func test_grab_goes_through_a_raised_shield() -> void:
	_player.set_guard(true)
	_player.snap_face(_attacker.global_position - _player.global_position)
	_grab()
	assert_eq(_state(), PlayerStates.GRABBED)
	assert_eq(_stats.health, _stats.max_health)
	assert_true(_player.hurtbox.invulnerable)


func test_dodge_escapes_a_grab() -> void:
	_player.hurtbox.invulnerable = true
	_grab()
	assert_ne(_state(), PlayerStates.GRABBED)


func test_slam_hurts_then_the_player_stands_up() -> void:
	_grab()
	_slam(15.0)
	assert_eq(_stats.health, _stats.max_health - 15.0)
	assert_eq(_state(), PlayerStates.GRABBED)
	assert_true(_player.hurtbox.invulnerable)
	_events.action_end()
	assert_eq(_state(), PlayerStates.GRABBED, "Still on the way up.")
	_events.action_end()
	assert_eq(_state(), PlayerStates.IDLE)
	assert_false(_player.hurtbox.invulnerable)


func test_lethal_slam_kills_on_the_ground() -> void:
	_grab()
	_slam(_stats.max_health)
	assert_eq(_state(), PlayerStates.DEAD)
	assert_true(_player.hurtbox.invulnerable)
	assert_eq(_player.model._animation_player.assigned_animation, AnimNames.GRABBED)


func test_grab_without_a_slam_lets_the_player_go() -> void:
	_grab()
	for i: int in 40:
		_player.state_machine.physics_update(0.05)
	assert_ne(_state(), PlayerStates.GRABBED)
