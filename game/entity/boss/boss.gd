# gdlint:ignore-file:file-length
# gdlint:ignore-file:god-class-functions
class_name Boss
extends CharacterBody3D
## Two-phase boss. Waits for the encounter to start, chases, picks an attack by
## phase and distance. A single hit never interrupts it. A broken posture does.

#region Constants & Signals
const GRAVITY: float = 20.0

## An AoE with a shake radius hit the floor at `origin`. The level passes it on
## to the player, so the camera shakes even without a hit.
signal impact_landed(origin: Vector3, attack: AttackData)
#endregion

#region Exports
@export var stats: CharacterStats
@export var moveset: BossMoveset
@export var encounter: BossEncounter
@export var area_state: AreaState
@export var target: Node3D

@export_group("AI")
@export_range(0.5, 20.0, 0.1) var turn_speed: float = 3.0
## 0 = random seed. Any other value makes the attack choice deterministic (tests).
@export var rng_seed: int = 0
#endregion

#region State
## 1 or 2. Phase 2 starts once, when the health ratio reaches the moveset threshold.
var phase: int = 1

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _initial_transform: Transform3D
var _dead: bool = false
var _shift_started: bool = false
var _gravity: float = GRAVITY

@onready var _model: CharacterModel = %Model
@onready var _health: HealthComponent = %Health
@onready var _posture: PostureComponent = %Posture
@onready var _hurtbox: Hurtbox = %Hurtbox
@onready var _hitbox: Hitbox = %Hitbox
@onready var _body_hitbox: Hitbox = %BodyHitbox
@onready var _crowd: CrowdTimer = %CrowdTimer
@onready var _punisher: GuardPunisher = %GuardPunisher
@onready var _combat_feel: CombatFeel = %CombatFeel
@onready var _audio: ActorAudio = %ActorAudio
@onready var _aoe_hitbox: Hitbox = %AoeHitbox
@onready var _lock_on_point: Marker3D = %LockOnPoint
@onready var _state_machine: StateMachine = %StateMachine
@onready var _attack_state: BossAttackState = %Attack
#endregion


#region Lifecycle
func _enter_tree() -> void:
	# Children run _ready before this node, so wire the owner refs here.
	# @onready vars are not set yet in _enter_tree, so use %Name here.
	%Hitbox.attacker = self
	%BodyHitbox.attacker = self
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
	var socket: BoneAttachment3D = _model.get_weapon_socket()
	if socket != null:
		var local: Transform3D = _hitbox.transform
		_hitbox.reparent(socket, false)
		_hitbox.transform = local
	_hurtbox.hit_received.connect(_on_hurtbox_hit_received)
	_combat_feel.freeze_changed.connect(_model.set_frozen)
	_combat_feel.hurt.connect(_model.flash)
	_audio.bind(_state_machine, _model.get_events())
	_health.died.connect(_on_health_died)
	_posture.broken.connect(_on_posture_broken)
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
	if _combat_feel.is_frozen():
		return
	if not is_on_floor():
		velocity.y -= _gravity * delta
	var down: bool = PlayerStates.is_in(get_target(), PlayerStates.KNOCKDOWN)
	_crowd.tick(INF if down else distance_to_target(), delta)
	_punisher.tick(get_target(), delta)
	if _punisher.is_open():
		_try_punish()
	_state_machine.physics_update(delta)
	_posture.tick(delta)
	move_and_slide()
#endregion


#region Public API
## A random attack of the current phase that reaches `distance`. Null if none does.
## The attacks are the BossAttack children of the Attack state.
func choose_attack(distance: float) -> BossAttack:
	var attack: BossAttack = _attack_state.choose_attack(phase, distance, _rng, _crowd.is_crowded())
	if attack != null and attack.when_crowded:
		_crowd.reset()
	return attack


## Ids of the boss attacks (debug: dev console `boss attack <id>`).
func attack_ids() -> PackedStringArray:
	return _attack_state.attack_ids()


## Starts the attack `id` now, from any state. False when the boss is dead or has no such attack.
func force_attack(id: StringName) -> bool:
	var attack: BossAttack = _attack_state.find_attack(String(id))
	if _dead or attack == null:
		return false
	_state_machine.transition_to(BossStates.ATTACK, {BossAttackState.MSG_ATTACK: attack})
	return true


## Kills the boss at once (debug: dev console `kill`). Does nothing when already dead.
func kill() -> void:
	if _dead or stats == null:
		return
	_health.take_damage(stats.health)


## Posture as a 0 to 1 ratio (bug report).
func posture_ratio() -> float:
	return _posture.ratio()


func get_target() -> Node3D:
	if target == null or not is_instance_valid(target):
		target = get_tree().get_first_node_in_group(Groups.PLAYER) as Node3D
	return target


## False when there is no target or the player is dead.
func has_living_target() -> bool:
	var t: Node3D = get_target()
	return t != null and not (t is Player and (t as Player).is_dead())


func get_events() -> AnimationEvents:
	return _model.get_events()


func play_anim(anim: StringName, blend: float = CharacterModel.DEFAULT_BLEND) -> void:
	_model.play(anim, blend)


## Seconds from the start of an attack to its follow-through.
func model_action_length(anim: StringName) -> float:
	return _model.action_length(anim)


## Time of the first hitbox_on (x) and the last hitbox_off (y) of an attack.
func model_swing_window(anim: StringName) -> Vector2:
	return _model.swing_window(anim)


## Seconds left of the one-shot animation that plays now.
func model_time_left() -> float:
	return _model.time_left()


## Playback position in seconds of the current animation.
func model_position() -> float:
	return _model.current_position()


## Time of the first `method` event in `anim`. -1.0 when there is none.
func model_event_time(anim: StringName, method: StringName) -> float:
	return _model.event_time(anim, method)


func activate_hitbox(attack: AttackData) -> void:
	var hitbox: Hitbox = _body_hitbox if attack != null and attack.uses_body else _hitbox
	hitbox.activate(attack)


func deactivate_hitbox() -> void:
	_hitbox.deactivate()
	_body_hitbox.deactivate()


func activate_aoe(attack: AttackData) -> void:
	_aoe_hitbox.activate(attack)
	if attack != null and attack.shake_radius > 0.0:
		impact_landed.emit(global_position, attack)


func deactivate_aoe() -> void:
	_aoe_hitbox.deactivate()


func deactivate_hitboxes() -> void:
	deactivate_hitbox()
	_aoe_hitbox.deactivate()


func set_invulnerable(value: bool) -> void:
	_hurtbox.invulnerable = value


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


## Leaves the ground at `vertical_speed`. `gravity` pulls the boss down until `land`.
func launch(vertical_speed: float, gravity: float) -> void:
	_gravity = gravity
	velocity.y = vertical_speed


## Ends a leap: normal gravity, no horizontal speed.
func land() -> void:
	_gravity = GRAVITY
	stop()


## Removes the horizontal speed.
func stop() -> void:
	velocity.x = 0.0
	velocity.z = 0.0


## Called by the PhaseShift state at the end of the roar.
func finish_phase_shift() -> void:
	phase = 2


## Called by the Dead state.
func die() -> void:
	_dead = true
	deactivate_hitboxes()
	_lock_on_point.remove_from_group(Groups.LOCKABLE)
	collision_layer = 0
	collision_mask = 0
	_hurtbox.set_deferred(&"monitorable", false)
	velocity = Vector3.ZERO
	if encounter != null:
		encounter.defeat()
#endregion


#region Helpers
## Strikes a player with a broken guard, when an attack is fast enough.
func _try_punish() -> void:
	var state: StringName = _state_machine.current_name()
	if not state in [BossStates.CHASE, BossStates.ATTACK, BossStates.RECOVER]:
		return
	if state == BossStates.ATTACK and not _attack_state.is_swing_over():
		return
	var attack: BossAttack = _attack_state.choose_punish(distance_to_target(), _punisher.time_left())
	if attack == null:
		return
	_punisher.use()
	_state_machine.transition_to(BossStates.ATTACK, {BossAttackState.MSG_ATTACK: attack})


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
	return _state_machine.current_name() == state
#endregion


#region Signal Handlers
func _on_hurtbox_hit_received(attack: AttackData, _attacker: Node3D) -> void:
	if _dead:
		return
	_health.take_damage(attack.damage)
	if _dead:
		return
	_posture.add(attack.posture_amount())


func _on_health_died() -> void:
	_state_machine.transition_to(BossStates.DEAD)


func _on_posture_broken() -> void:
	if _dead or _is_state(BossStates.PHASE_SHIFT) or _is_state(BossStates.POSTURE_BREAK):
		return
	_state_machine.transition_to(BossStates.POSTURE_BREAK)


func _on_stats_changed() -> void:
	if _dead or _shift_started or phase != 1 or moveset == null or stats.is_dead():
		return
	if moveset.phase_for_ratio(stats.health / stats.max_health) != 2:
		return
	_shift_started = true
	_state_machine.transition_to(BossStates.PHASE_SHIFT)


func _on_area_state_reset_requested() -> void:
	if encounter != null and encounter.is_defeated():
		return
	_dead = false
	_shift_started = false
	phase = 1
	global_transform = _initial_transform
	velocity = Vector3.ZERO
	_gravity = GRAVITY
	collision_layer = PhysicsLayers.ENEMY_BODY
	collision_mask = PhysicsLayers.WORLD | PhysicsLayers.PLAYER_BODY | PhysicsLayers.ENEMY_BODY
	_hurtbox.monitorable = true
	if not _lock_on_point.is_in_group(Groups.LOCKABLE):
		_lock_on_point.add_to_group(Groups.LOCKABLE)
	_posture.reset()
	_crowd.reset()
	_state_machine.transition_to(BossStates.IDLE)
	if encounter != null:
		encounter.reset()
#endregion
