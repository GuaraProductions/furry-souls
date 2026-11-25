class_name EnemyBasic
extends CharacterBody3D
## Basic melee enemy. Chases the player, picks an attack by distance, recovers.

signal died

const GRAVITY: float = 20.0

@export var stats: CharacterStats
@export var weapon: WeaponData
@export var area_state: AreaState
@export var target: Node3D

@export_group("AI")
@export_range(1.0, 50.0, 0.5) var detect_range: float = 10.0
@export_range(0.5, 20.0, 0.1) var turn_speed: float = 6.0
@export_range(0.0, 5.0, 0.05) var recover_time: float = 0.6
## 0 = random seed. Any other value makes the attack choice deterministic (tests).
@export var rng_seed: int = 0

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _initial_transform: Transform3D
var _dead: bool = false


func _enter_tree() -> void:
	# Children run _ready before this node, so wire the owner refs here.
	%Hitbox.attacker = self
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
	var socket: BoneAttachment3D = %Model.get_weapon_socket()
	if socket != null:
		var local: Transform3D = %Hitbox.transform
		%Hitbox.reparent(socket, false)
		%Hitbox.transform = local
	%Hurtbox.hit_received.connect(_on_hurtbox_hit_received)
	%Health.died.connect(_on_health_died)
	if area_state != null:
		area_state.reset_requested.connect(_on_area_state_reset_requested)


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	%StateMachine.physics_update(delta)
	move_and_slide()


func get_target() -> Node3D:
	if target == null or not is_instance_valid(target):
		target = get_tree().get_first_node_in_group(Groups.PLAYER) as Node3D
	return target


func get_rng() -> RandomNumberGenerator:
	return _rng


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


## Flat distance to the target. INF when there is no target.
func distance_to_target() -> float:
	var t: Node3D = get_target()
	if t == null:
		return INF
	var d: Vector3 = t.global_position - global_position
	d.y = 0.0
	return d.length()


## The longest reach among the light attacks.
func max_reach() -> float:
	var best: float = 0.0
	for attack: AttackData in weapon.light_attacks:
		best = maxf(best, attack.reach)
	return best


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


## Kills the enemy at once (fell off the map). Does nothing when already dead.
func kill() -> void:
	if _dead or stats == null:
		return
	%Health.take_damage(stats.health)


## Called by the Dead state.
func die() -> void:
	_dead = true
	%Hitbox.deactivate()
	%LockOnPoint.remove_from_group(Groups.LOCKABLE)
	collision_layer = 0
	collision_mask = 0
	%Hurtbox.set_deferred(&"monitorable", false)
	velocity = Vector3.ZERO
	died.emit()


func _warn_null_exports() -> void:
	if stats == null:
		push_warning("EnemyBasic '%s': stats is null." % name)
	if weapon == null:
		push_warning("EnemyBasic '%s': weapon is null." % name)
	if area_state == null:
		push_warning("EnemyBasic '%s': area_state is null." % name)


func _on_hurtbox_hit_received(attack: AttackData, _attacker: Node3D) -> void:
	if _dead:
		return
	%Health.take_damage(attack.damage)
	if _dead:
		return
	if %StateMachine.current_name() != EnemyBasicStates.ATTACK:
		%StateMachine.transition_to(EnemyBasicStates.HIT,
				{EnemyHitState.MSG_STAGGER: attack.stagger_time})


func _on_health_died() -> void:
	%StateMachine.transition_to(EnemyBasicStates.DEAD)


func _on_area_state_reset_requested() -> void:
	_dead = false
	global_transform = _initial_transform
	velocity = Vector3.ZERO
	collision_layer = PhysicsLayers.ENEMY_BODY
	collision_mask = PhysicsLayers.WORLD | PhysicsLayers.PLAYER_BODY | PhysicsLayers.ENEMY_BODY
	%Hurtbox.monitorable = true
	if not %LockOnPoint.is_in_group(Groups.LOCKABLE):
		%LockOnPoint.add_to_group(Groups.LOCKABLE)
	%StateMachine.transition_to(EnemyBasicStates.IDLE)
