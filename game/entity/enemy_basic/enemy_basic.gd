class_name EnemyBasic
extends CharacterBody3D
## Basic melee enemy. Chases the player, picks an attack by distance, recovers.

#region Constants & Signals
signal died

const GRAVITY: float = 20.0
#endregion

#region Exports
@export var stats: CharacterStats
@export var area_state: AreaState
@export var target: Node3D

@export_group("AI")
@export_range(1.0, 50.0, 0.5) var detect_range: float = 10.0
## Radius around the spawn position (home). Outside it, the enemy stops the chase and goes home.
@export_range(1.0, 100.0, 0.5) var influence_radius: float = 12.0
@export_range(0.5, 20.0, 0.1) var turn_speed: float = 6.0
## 0 = random seed. Any other value makes the attack choice deterministic (tests).
@export var rng_seed: int = 0
#endregion

#region State
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _initial_transform: Transform3D
var _dead: bool = false

@onready var _model: CharacterModel = %Model
@onready var _health: HealthComponent = %Health
@onready var _hurtbox: Hurtbox = %Hurtbox
@onready var _hitbox: Hitbox = %Hitbox
@onready var _body_hitbox: Hitbox = %BodyHitbox
@onready var _crowd: CrowdTimer = %CrowdTimer
@onready var _punisher: GuardPunisher = %GuardPunisher
@onready var _combat_feel: CombatFeel = %CombatFeel
@onready var _audio: ActorAudio = %ActorAudio
@onready var _lock_on_point: Marker3D = %LockOnPoint
@onready var _state_machine: StateMachine = %StateMachine
@onready var _attack_state: EnemyAttackState = %Attack
#endregion


#region Lifecycle
func _enter_tree() -> void:
	# Children run _ready before this node, so wire the owner refs here.
	# @onready vars are not set yet in _enter_tree, so use %Name here.
	%Hitbox.attacker = self
	%BodyHitbox.attacker = self
	%Hurtbox.owner_body = self
	# The root exports are the single source: the level sets them per enemy.
	if stats != null:
		%Health.stats = stats
		%HealthBar.stats = stats
	if area_state != null:
		%Health.area_state = area_state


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
	if area_state != null:
		area_state.reset_requested.connect(_on_area_state_reset_requested)


func _physics_process(delta: float) -> void:
	if _combat_feel.is_frozen():
		return
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	var down: bool = PlayerStates.is_in(get_target(), PlayerStates.KNOCKDOWN)
	_crowd.tick(INF if down else distance_to_target(), delta)
	_punisher.tick(get_target(), delta)
	if _punisher.is_open():
		_try_punish()
	_state_machine.physics_update(delta)
	move_and_slide()
#endregion


#region Public API
func get_target() -> Node3D:
	if target == null or not is_instance_valid(target):
		target = get_tree().get_first_node_in_group(Groups.PLAYER) as Node3D
	return target


func get_rng() -> RandomNumberGenerator:
	return _rng


func get_events() -> AnimationEvents:
	return _model.get_events()


func play_anim(anim: StringName, blend: float = CharacterModel.DEFAULT_BLEND) -> void:
	_model.play(anim, blend)


func get_model() -> CharacterModel:
	return _model


func activate_hitbox(attack: AttackData) -> void:
	var hitbox: Hitbox = _body_hitbox if attack != null and attack.uses_body else _hitbox
	hitbox.activate(attack)


func deactivate_hitbox() -> void:
	_hitbox.deactivate()
	_body_hitbox.deactivate()


## Flat distance to the target. INF when there is no target.
func distance_to_target() -> float:
	var t: Node3D = get_target()
	return INF if t == null else _flat_distance(t.global_position, global_position)


func home_position() -> Vector3:
	return _initial_transform.origin


func distance_to_home() -> float:
	return _flat_distance(home_position(), global_position)


## True when the target is alive and inside the influence area (flat distance to home).
func is_target_in_influence() -> bool:
	var t: Node3D = get_target()
	if t is Player and (t as Player).is_dead():
		return false
	return t != null and _flat_distance(t.global_position, home_position()) <= influence_radius


## True when the target is close enough to detect and inside the influence area.
func can_engage_target() -> bool:
	return distance_to_target() <= detect_range and is_target_in_influence()


## A random attack that reaches `distance`. Null if none does.
func choose_attack(distance: float) -> EnemyAttack:
	var attack: EnemyAttack = _attack_state.choose_attack(distance, _rng, _crowd.is_crowded())
	if attack != null and attack.when_crowded:
		_crowd.reset()
	return attack


## The longest reach among the attacks (EnemyAttack children of the Attack state).
func max_reach() -> float:
	return _attack_state.max_reach()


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


## Removes the horizontal speed.
func stop() -> void:
	velocity.x = 0.0
	velocity.z = 0.0


## Kills the enemy at once (fell off the map). Does nothing when already dead.
## The body is out of the map, so it is hidden until the area reset.
func kill() -> void:
	if _dead or stats == null:
		return
	_health.take_damage(stats.health)
	visible = false


## Called by the Dead state. The enemy is not freed: the area reset brings it back.
## Physics stops, because a body with no collision mask falls forever.
func die() -> void:
	_dead = true
	set_physics_process(false)
	deactivate_hitbox()
	_lock_on_point.remove_from_group(Groups.LOCKABLE)
	collision_layer = 0
	collision_mask = 0
	_hurtbox.set_deferred(&"monitorable", false)
	velocity = Vector3.ZERO
	died.emit()


func heal(amount: float) -> void:
	if _health:
		_health.heal(amount)
#endregion


#region Helpers
## Strikes a player with a broken guard, when an attack is fast enough.
func _try_punish() -> void:
	var state: StringName = _state_machine.current_name()
	if not state in [EnemyBasicStates.CHASE, EnemyBasicStates.ATTACK, EnemyBasicStates.RECOVER]:
		return
	if state == EnemyBasicStates.ATTACK and not _attack_state.is_swing_over():
		return
	var attack: EnemyAttack = _attack_state.choose_punish(distance_to_target(), _punisher.time_left())
	if attack == null:
		return
	_punisher.use()
	_state_machine.transition_to(EnemyBasicStates.ATTACK, {EnemyAttackState.MSG_ATTACK: attack})


func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _warn_null_exports() -> void:
	if stats == null:
		push_warning("EnemyBasic '%s': stats is null." % name)
	if area_state == null:
		push_warning("EnemyBasic '%s': area_state is null." % name)
#endregion


#region Signal Handlers
func _on_hurtbox_hit_received(attack: AttackData, _attacker: Node3D) -> void:
	if _dead:
		return
	_health.take_damage(attack.damage)
	if _dead:
		return
	if _state_machine.current_name() == EnemyBasicStates.ATTACK and not attack.interrupts:
		_model.flinch(_hurtbox.contact_direction)
		return
	_state_machine.transition_to(EnemyBasicStates.HIT,
			{EnemyHitState.MSG_STAGGER: attack.stagger_time})


func _on_health_died() -> void:
	_state_machine.transition_to(EnemyBasicStates.DEAD)


func _on_area_state_reset_requested() -> void:
	_dead = false
	visible = true
	set_physics_process(true)
	global_transform = _initial_transform
	velocity = Vector3.ZERO
	collision_layer = PhysicsLayers.ENEMY_BODY
	collision_mask = PhysicsLayers.WORLD | PhysicsLayers.PLAYER_BODY | PhysicsLayers.ENEMY_BODY
	_hurtbox.monitorable = true
	if not _lock_on_point.is_in_group(Groups.LOCKABLE):
		_lock_on_point.add_to_group(Groups.LOCKABLE)
	_crowd.reset()
	_state_machine.transition_to(EnemyBasicStates.IDLE)
#endregion
