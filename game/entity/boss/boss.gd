# gdlint:ignore-file:file-length
class_name Boss
extends CharacterBody3D
## Two-phase boss. Waits for the encounter to start, chases, picks an attack by
## phase and distance. A single hit never interrupts it. A broken posture does.

const GRAVITY: float = 20.0

@export var stats: CharacterStats
@export var moveset: BossMoveset
@export var encounter: BossEncounter
@export var area_state: AreaState
@export var target: Node3D

@export_group("AI")
@export_range(0.5, 20.0, 0.1) var turn_speed: float = 3.0
@export_range(0.0, 5.0, 0.05) var recover_time: float = 0.8
## 0 = random seed. Any other value makes the attack choice deterministic (tests).
@export var rng_seed: int = 0

## 1 or 2. Phase 2 starts once, when the health ratio reaches the moveset threshold.
var phase: int = 1

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _initial_transform: Transform3D
var _dead: bool = false
var _shift_started: bool = false


func _enter_tree() -> void:
	# Children run _ready before this node, so wire the owner refs here.
	%Hitbox.attacker = self
	%AoeHitbox.attacker = self
	%Hurtbox.owner_body = self
	if stats != null:
		%Health.stats = stats
	if area_state != null:
		%Health.area_state = area_state
	if moveset != null:
		%Posture.moveset = moveset


func _ready() -> void:
	_initial_transform = global_transform
	if rng_seed != 0:
		_rng.seed = rng_seed
	else:
		_rng.randomize()
	_warn_null_exports()
	var socket: BoneAttachment3D = %Model.get_weapon_socket()
	if socket != null:
		var local: Transform3D = %Hitbox.transform
		%Hitbox.reparent(socket, false)
		%Hitbox.transform = local
	%Hurtbox.hit_received.connect(_on_hurtbox_hit_received)
	%Health.died.connect(_on_health_died)
	%Posture.broken.connect(_on_posture_broken)
	if stats != null:
		stats.changed.connect(_on_stats_changed)
	if area_state != null:
		area_state.reset_requested.connect(_on_area_state_reset_requested)


func _exit_tree() -> void:
	if stats != null and stats.changed.is_connected(_on_stats_changed):
		stats.changed.disconnect(_on_stats_changed)
	if area_state != null and area_state.reset_requested.is_connected(
			_on_area_state_reset_requested):
		area_state.reset_requested.disconnect(_on_area_state_reset_requested)


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	%StateMachine.physics_update(delta)
	%Posture.tick(delta)
	move_and_slide()


## A random attack of the current phase that reaches `distance`. Null if none does.
func choose_attack(distance: float) -> AttackData:
	if moveset == null:
		return null
	var options: Array[AttackData] = []
	for attack: AttackData in moveset.attacks_for_phase(phase):
		if attack != null and attack.in_range(distance):
			options.append(attack)
	if options.is_empty():
		return null
	return options[_rng.randi_range(0, options.size() - 1)]


func get_target() -> Node3D:
	if target == null or not is_instance_valid(target):
		target = get_tree().get_first_node_in_group(Groups.PLAYER) as Node3D
	return target


func get_events() -> AnimationEvents:
	return %Model.get_events()


func play_anim(anim: StringName) -> void:
	%Model.play(anim)


func model_animation_length(anim: StringName) -> float:
	return %Model.animation_length(anim)


func activate_hitbox(attack: AttackData) -> void:
	%Hitbox.activate(attack)


func deactivate_hitbox() -> void:
	%Hitbox.deactivate()


func activate_aoe(attack: AttackData) -> void:
	%AoeHitbox.activate(attack)


func deactivate_aoe() -> void:
	%AoeHitbox.deactivate()


func deactivate_hitboxes() -> void:
	%Hitbox.deactivate()
	%AoeHitbox.deactivate()


func set_invulnerable(value: bool) -> void:
	%Hurtbox.invulnerable = value


## Flat distance to the target. INF when there is no target.
func distance_to_target() -> float:
	var t: Node3D = get_target()
	if t == null:
		return INF
	var d: Vector3 = t.global_position - global_position
	d.y = 0.0
	return d.length()


func turn_toward(point: Vector3, delta: float) -> void:
	var d: Vector3 = point - global_position
	d.y = 0.0
	if d.is_zero_approx():
		return
	var wanted: float = atan2(-d.x, -d.z)
	rotation.y = lerp_angle(rotation.y, wanted, clampf(turn_speed * delta, 0.0, 1.0))


func move_forward(speed: float, _delta: float) -> void:
	var forward: Vector3 = -global_transform.basis.z
	velocity.x = forward.x * speed
	velocity.z = forward.z * speed


## Called by the PhaseShift state at the end of the roar.
func finish_phase_shift() -> void:
	phase = 2


## Called by the Dead state.
func die() -> void:
	_dead = true
	deactivate_hitboxes()
	%LockOnPoint.remove_from_group(Groups.LOCKABLE)
	collision_layer = 0
	collision_mask = 0
	%Hurtbox.set_deferred(&"monitorable", false)
	velocity = Vector3.ZERO
	if encounter != null:
		encounter.defeat()


func _warn_null_exports() -> void:
	if stats == null:
		push_warning("Boss '%s': stats is null." % name)
	if moveset == null:
		push_warning("Boss '%s': moveset is null." % name)
	if encounter == null:
		push_warning("Boss '%s': encounter is null." % name)
	if area_state == null:
		push_warning("Boss '%s': area_state is null." % name)


func _is_state(state: StringName) -> bool:
	return %StateMachine.current_name() == state


func _on_hurtbox_hit_received(attack: AttackData, _attacker: Node3D) -> void:
	if _dead:
		return
	%Health.take_damage(attack.damage)
	if _dead:
		return
	%Posture.add(attack.posture_amount())


func _on_health_died() -> void:
	%StateMachine.transition_to(BossStates.DEAD)


func _on_posture_broken() -> void:
	if _dead or _is_state(BossStates.PHASE_SHIFT) or _is_state(BossStates.POSTURE_BREAK):
		return
	%StateMachine.transition_to(BossStates.POSTURE_BREAK)


func _on_stats_changed() -> void:
	if _dead or _shift_started or phase != 1 or moveset == null or stats.is_dead():
		return
	if moveset.phase_for_ratio(stats.health / stats.max_health) != 2:
		return
	_shift_started = true
	%StateMachine.transition_to(BossStates.PHASE_SHIFT)


func _on_area_state_reset_requested() -> void:
	if encounter != null and encounter.is_defeated():
		return
	_dead = false
	_shift_started = false
	phase = 1
	global_transform = _initial_transform
	velocity = Vector3.ZERO
	collision_layer = PhysicsLayers.ENEMY_BODY
	collision_mask = PhysicsLayers.WORLD | PhysicsLayers.PLAYER_BODY | PhysicsLayers.ENEMY_BODY
	%Hurtbox.monitorable = true
	if not %LockOnPoint.is_in_group(Groups.LOCKABLE):
		%LockOnPoint.add_to_group(Groups.LOCKABLE)
	%Posture.reset()
	%StateMachine.transition_to(BossStates.IDLE)
	if encounter != null:
		encounter.reset()
