class_name AttackState
extends ActionState
## Plays one player attack. The attacks are the PlayerAttack children of this node.
## Chain attacks play in child order and loop. The sprint attack plays when the
## attack starts from Sprint. The hit window comes from the animation events.
## A leap (leap_height > 0) leaves the ground at the takeoff event, flies forward
## and lands at the aoe_on event, where the area hitbox turns on.

## Part of the animation in which a ground attack moves forward.
@export_range(0.0, 1.0, 0.05) var move_portion: float = 0.5

@export_group("Leap")
## With a lock-on target, a leap lands this far from the target.
@export_range(0.0, 5.0, 0.1) var leap_stop_distance: float = 1.2

var _chain: Array[AttackData] = []
var _sprint_attack: AttackData
var _attack: AttackData
var _time: float = 0.0
var _duration: float = 0.0
var _leap_speed: float = 0.0
var _airborne: bool = false


func _ready() -> void:
	for child: Node in get_children():
		var attack: PlayerAttack = child as PlayerAttack
		if attack == null or attack.data == null:
			continue
		if attack.from_sprint:
			_sprint_attack = attack.data
		else:
			_chain.append(attack.data)
	if _chain.is_empty():
		push_warning("AttackState '%s': no PlayerAttack children in the chain." % name)


## The attack that plays now. Null when the state is not active.
func current_attack() -> AttackData:
	return _attack


func enter(msg: Dictionary) -> void:
	super.enter(msg)
	_attack = _select_attack(msg)
	if _attack == null:
		request(PlayerStates.IDLE)
		return
	player.stamina.spend(_attack.stamina_cost)
	player.snap_face(_facing())
	_time = 0.0
	_airborne = false
	_duration = _model.animation_length(_attack.animation)
	_bind(_events.hitbox_enabled, _on_hitbox_enabled)
	_bind(_events.hitbox_disabled, _on_hitbox_disabled)
	_bind(_events.took_off, _on_took_off)
	_bind(_events.aoe_enabled, _on_aoe_enabled)
	_bind(_events.aoe_disabled, _on_aoe_disabled)
	_play(_attack.animation)


func exit() -> void:
	super.exit()
	player.hitbox.deactivate()
	player.aoe_hitbox.deactivate()
	if _airborne:
		player.land()
		_airborne = false
	_attack = null


func physics_update(delta: float) -> void:
	super.physics_update(delta)
	if _attack == null:
		return
	_time += delta
	var forward: Vector3 = -player.global_basis.z
	if _is_leap():
		if _airborne:
			player.velocity.x = forward.x * _leap_speed
			player.velocity.z = forward.z * _leap_speed
		return
	var window: float = _duration * move_portion
	if window > 0.0 and _time < window:
		player.velocity.x = forward.x * _attack.move_distance / window
		player.velocity.z = forward.z * _attack.move_distance / window


## The sprint attack when the message asks for it, else the chain attack of the step.
func _select_attack(msg: Dictionary) -> AttackData:
	if msg.get(PlayerStates.KEY_FROM_SPRINT, false) and _sprint_attack != null:
		player.chain_step = -1 # The next attack in this state starts the chain.
		return _sprint_attack
	if _chain.is_empty():
		return null
	var step: int = msg.get(PlayerStates.KEY_STEP, 0)
	player.chain_step = step % _chain.size()
	return _chain[player.chain_step]


## Toward the target, else the move direction, else forward.
func _facing() -> Vector3:
	if player.has_lock():
		return player.lock_direction()
	var direction: Vector3 = player.move_direction()
	return direction if not direction.is_zero_approx() else -player.global_basis.z


func _is_leap() -> bool:
	return _attack.leap_height > 0.0


## Ground distance of a leap: move_distance, shorter when the lock-on target is closer.
func _leap_distance() -> float:
	if not player.has_lock():
		return _attack.move_distance
	var to_target: Vector3 = player.lock_direction()
	var flat: float = Vector2(to_target.x, to_target.z).length()
	return clampf(flat - leap_stop_distance, 0.0, _attack.move_distance)


## Seconds from takeoff to impact (aoe_on). 0.0 when an event is missing.
func _flight_time() -> float:
	var takeoff: float = _model.event_time(_attack.animation, AnimationEvents.METHOD_TAKEOFF)
	var impact: float = _model.event_time(_attack.animation, AnimationEvents.METHOD_AOE_ON)
	if takeoff < 0.0 or impact <= takeoff:
		return 0.0
	return impact - takeoff


func _on_hitbox_enabled() -> void:
	player.hitbox.activate(_attack)


func _on_hitbox_disabled() -> void:
	player.hitbox.deactivate()


func _on_took_off() -> void:
	if not _is_leap():
		return
	var flight: float = _flight_time()
	if flight <= 0.0:
		push_warning("AttackState: '%s' needs takeoff and aoe_on events." % _attack.animation)
		return
	_leap_speed = _leap_distance() / flight
	player.launch(LeapArc.launch_speed(_attack.leap_height, flight), LeapArc.gravity(_attack.leap_height, flight))
	_airborne = true


func _on_aoe_enabled() -> void:
	if _airborne:
		player.land()
		_airborne = false
	player.aoe_hitbox.activate(_attack)


func _on_aoe_disabled() -> void:
	player.aoe_hitbox.deactivate()
