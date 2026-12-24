# gdlint:ignore-file:file-length
# gdlint:ignore-file:god-class-functions
class_name Player
extends CharacterBody3D
## The player: wires the components and gives the states shared helpers.

#region Constants & Signals
signal died
signal lock_target_changed(target: Node3D)
## Emitted when a fog crossing ends (see `start_traverse`).
signal traverse_finished
## Emitted when a rest ends on its own (see `start_rest`). Not when it is interrupted.
signal rest_finished

const GUARD_REGEN_MULTIPLIER: float = 0.5
#endregion

#region Exports
@export var stats: CharacterStats
@export var controls: PlayerControls
@export var area_state: AreaState

@export_group("Feel")
@export_range(1.0, 40.0, 0.5) var turn_speed: float = 14.0
## An action pressed during another action stays valid for this long.
@export_range(0.0, 1.0, 0.05) var buffer_window: float = 0.3
## Dodge held longer than this is a sprint. Shorter is a roll.
@export_range(0.1, 1.0, 0.05) var sprint_hold_time: float = 0.25
#endregion

#region State
var input_state: PlayerInput
var lock_target: Node3D
var chain_step: int = 0

var _interactable: Node

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
## Gravity while in the air. A leap changes it until it lands.
var _air_gravity: float = _gravity
## Vertical speed that the next physics frame starts with (set by `launch`).
var _launch_speed: float = 0.0

@onready var model: CharacterModel = %Model
@onready var stamina: StaminaComponent = %Stamina
@onready var health: HealthComponent = %Health
@onready var hurtbox: Hurtbox = %Hurtbox
@onready var hitbox: Hitbox = %Hitbox
@onready var aoe_hitbox: Hitbox = %AoeHitbox
@onready var lock_on: LockOnComponent = %LockOn
@onready var combat_feel: CombatFeel = %CombatFeel
@onready var _audio: ActorAudio = %ActorAudio
@onready var _knockback: Knockback = %Knockback
@onready var camera: ThirdPersonCamera = %Camera
@onready var state_machine: StateMachine = %StateMachine
#endregion


#region Lifecycle
func _ready() -> void:
	set_process(false)
	add_to_group(Groups.PLAYER)
	if not _check_exports():
		return
	input_state = PlayerInput.new(controls, sprint_hold_time, buffer_window)
	hitbox.reparent(model.get_weapon_socket(), false)
	lock_on.target_changed.connect(_on_lock_on_target_changed)
	hurtbox.hit_received.connect(_on_hurtbox_hit_received)
	hurtbox.hit_blocked.connect(_on_hurtbox_hit_blocked)
	combat_feel.freeze_changed.connect(model.set_frozen)
	combat_feel.hurt.connect(model.flash)
	combat_feel.shake_requested.connect(camera.shake)
	combat_feel.stats = stats
	_audio.bind(state_machine, model.get_events())
	health.died.connect(_on_health_died)
	area_state.reset_requested.connect(_on_area_state_reset_requested)


func _notification(what: int) -> void:
	if what == NOTIFICATION_UNPAUSED and input_state != null:
		input_state.sync_held()


func _physics_process(delta: float) -> void:
	if combat_feel.is_frozen():
		return
	var vertical: float = 0.0 if is_on_floor() else velocity.y - _air_gravity * delta
	if _launch_speed > 0.0:
		vertical = _launch_speed
		_launch_speed = 0.0
	velocity = Vector3(0.0, vertical, 0.0)
	input_state.tick(delta)
	stamina.tick(delta)
	lock_on.update(global_position)
	state_machine.physics_update(delta)
	velocity += _knockback.tick(delta)
	move_and_slide()


func _unhandled_input(event: InputEvent) -> void:
	if state_machine.current_name() == PlayerStates.DEAD:
		return
	if event.is_action_pressed(controls.interact):
		_try_interact()
		return
	if _current_is(PlayerStates.FOG_TRAVERSE) or _current_is(PlayerStates.REST):
		return
	input_state.track(event)
	_handle_lock_on(event)
	state_machine.handle_input(event)
#endregion


#region Public API
## Starts the action of an input action (or the sprint). False if it cannot start.
func try_action(action: StringName) -> bool:
	if not stamina.can_act():
		return false
	var target: StringName = input_state.state_for(action)
	if target == &"":
		return false
	if target == PlayerStates.DRINK and not health.use_flask():
		return false
	var msg: Dictionary = {}
	if target == PlayerStates.LIGHT_ATTACK or target == PlayerStates.HEAVY_ATTACK:
		msg[PlayerStates.KEY_STEP] = chain_step + 1 if _current_is(target) else 0
		msg[PlayerStates.KEY_FROM_SPRINT] = _current_is(PlayerStates.SPRINT)
	state_machine.transition_to(target, msg)
	return true


## A one-shot state calls this when it ends: run the buffered action or go to Idle.
func finish_action() -> void:
	var action: StringName = input_state.consume_buffer()
	if action != &"" and try_action(action):
		return
	state_machine.transition_to(PlayerStates.IDLE)


## Sets the thing the interact action works on (a fog gate, a bonfire). Null clears it.
func set_interactable(target: Node) -> void:
	_interactable = target


## Clears the interactable only if it is still `target`.
func clear_interactable(target: Node) -> void:
	if _interactable == target:
		_interactable = null


## Walks the player straight to `to` in about one second, then goes to Idle.
func start_traverse(to: Vector3) -> void:
	state_machine.transition_to(PlayerStates.FOG_TRAVERSE, {FogTraverseState.KEY_TARGET: to})


## Turns to `facing` and rests. The player cannot act or be hit until the rest ends.
func start_rest(facing: Vector3) -> void:
	state_machine.transition_to(PlayerStates.REST, {RestState.KEY_FACING: facing})


## Starts a leap: the next physics frame goes up at `vertical_speed`, and `gravity`
## pulls the player down until `land`.
func launch(vertical_speed: float, gravity: float) -> void:
	_launch_speed = vertical_speed
	_air_gravity = gravity


## Ends a leap: normal gravity again.
func land() -> void:
	_launch_speed = 0.0
	_air_gravity = _gravity


## Drops the lock-on target, if any.
func release_lock() -> void:
	if has_lock():
		lock_on.toggle(global_position, -global_basis.z)


## Kills the player at once (fell off the map). Does nothing when already dead.
func kill() -> void:
	health.take_damage(stats.health)


## An impact (a boss stomp) hit the floor at `origin`. The camera shakes less
## with distance, and not at all outside the attack's shake radius.
func feel_impact(origin: Vector3, attack: AttackData) -> void:
	if attack == null or _current_is(PlayerStates.DEAD):
		return
	camera.shake_at(origin, attack.camera_shake, attack.shake_radius)


## Raw move keys, y is negative when forward is pressed.
func move_input() -> Vector2:
	return Input.get_vector(controls.move_left, controls.move_right, controls.move_forward, controls.move_back)


## Move direction in the world, relative to the camera. Length 0 to 1.
func move_direction() -> Vector3:
	var raw: Vector2 = move_input()
	return camera.flat_right() * raw.x - camera.flat_forward() * raw.y


func apply_move(speed: float, _delta: float) -> void:
	var direction: Vector3 = move_direction()
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed


func face(direction: Vector3, delta: float) -> void:
	if Vector2(direction.x, direction.z).is_zero_approx():
		return
	var weight: float = 1.0 - exp(-turn_speed * delta)
	rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), weight)


func snap_face(direction: Vector3) -> void:
	if not Vector2(direction.x, direction.z).is_zero_approx():
		rotation.y = atan2(-direction.x, -direction.z)


## Locked: face the target. Free: face the move direction.
func face_default(delta: float) -> void:
	face(lock_direction() if has_lock() else move_direction(), delta)


func lock_direction() -> Vector3:
	return lock_target.global_position - global_position


func set_guard(active: bool) -> void:
	hurtbox.blocking = active
	stamina.regen_multiplier = GUARD_REGEN_MULTIPLIER if active else 1.0


func is_dead() -> bool:
	return _current_is(PlayerStates.DEAD)


func has_lock() -> bool:
	return is_instance_valid(lock_target)
#endregion


#region Helpers
func _handle_lock_on(event: InputEvent) -> void:
	var view: Transform3D = camera.get_camera().global_transform
	if event.is_action_pressed(controls.lock_on):
		lock_on.toggle(view.origin, -view.basis.z)
	elif event.is_action_pressed(controls.target_next):
		lock_on.cycle(1, view.origin, -view.basis.z)
	elif event.is_action_pressed(controls.target_previous):
		lock_on.cycle(-1, view.origin, -view.basis.z)


func _try_interact() -> void:
	if not is_instance_valid(_interactable):
		return
	if _current_is(PlayerStates.IDLE) or _current_is(PlayerStates.JOG):
		_interactable.call(&"interact", self)


func _check_exports() -> bool:
	var exported: Dictionary[String, Object] = {"stats": stats, "controls": controls, "area_state": area_state}
	for key: String in exported:
		if exported[key] == null:
			push_warning("Player: %s is null." % key)
	if controls != null and not controls.missing_actions().is_empty():
		push_warning("Player: missing input actions %s." % [controls.missing_actions()])
	if model.get_weapon_socket() == null:
		push_warning("Player: the model has no weapon socket.")
	return not exported.values().has(null) and model.get_weapon_socket() != null


func _current_is(state_id: StringName) -> bool:
	return state_machine.current_name() == state_id
#endregion


#region Signal Handlers
func _on_lock_on_target_changed(target: Node3D) -> void:
	lock_target = target
	camera.set_lock_target(target)
	lock_target_changed.emit(target)


func _on_hurtbox_hit_received(attack: AttackData, attacker: Node3D) -> void:
	if _current_is(PlayerStates.DEAD):
		return
	health.take_damage(attack.damage) # A lethal hit goes to Dead through health.died.
	if _current_is(PlayerStates.DEAD) or _current_is(PlayerStates.GRABBED):
		return
	var launcher: Node3D = attacker if _current_is(PlayerStates.GUARD_BREAK) else null
	state_machine.transition_to(PlayerStates.after_hit(attack, launcher != null), {PlayerStates.KEY_ATTACK: attack,
			PlayerStates.KEY_LAUNCHER: launcher, PlayerStates.KEY_ATTACKER: attacker})


func _on_health_died() -> void:
	state_machine.transition_to(PlayerStates.DEAD, {PlayerStates.KEY_ON_GROUND: _current_is(PlayerStates.GRABBED)})


func _on_hurtbox_hit_blocked(attack: AttackData, _attacker: Node3D) -> void:
	if _current_is(PlayerStates.DEAD):
		return
	stamina.spend(attack.block_amount())
	state_machine.transition_to(PlayerStates.BLOCK_HIT if stamina.can_act() else PlayerStates.GUARD_BREAK)


func _on_area_state_reset_requested() -> void:
	state_machine.transition_to(PlayerStates.IDLE)
	velocity = Vector3.ZERO
	_knockback.stop()
	land()
	input_state.reset()
	set_guard(false)
	hurtbox.invulnerable = false
	if lock_target != null:
		lock_on.toggle(global_position, -global_basis.z)
#endregion
