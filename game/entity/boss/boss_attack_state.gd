class_name BossAttackState
extends BossState
## Plays one attack. The hit windows come from the animation events.
## Gap closers (min_reach > 0) turn during the wind-up, then move forward.
## Leaps (leap_height > 0) turn until the takeoff event, fly in an arc toward the
## target and land at the aoe_on event.
## The attacks are the BossAttack children of this node.

const MSG_ATTACK: StringName = &"attack"

@export_group("Gap closer")
## Seconds of wind-up in which a gap closer still turns toward the target.
@export_range(0.0, 2.0, 0.05) var turn_time: float = 0.4
## A gap closer stops moving when it is this close to the target.
@export_range(0.0, 5.0, 0.1) var stop_distance: float = 1.5

var _attacks: Array[BossAttack] = []
var _attack: AttackData
var _elapsed: float = 0.0
var _swinging: bool = false
var _speed: float = 0.0
var _airborne: bool = false


func _ready() -> void:
	for child: Node in get_children():
		if child is BossAttack:
			_attacks.append(child)
	if _attacks.is_empty():
		push_warning("BossAttackState '%s': no BossAttack children." % name)


## A random attack of `phase` that reaches `distance`. Null if none does.
## Reservoir sampling: one pass, no array allocation (Chase calls this each frame).
func choose_attack(phase: int, distance: float, rng: RandomNumberGenerator) -> AttackData:
	var chosen: AttackData = null
	var count: int = 0
	for attack: BossAttack in _attacks:
		if not attack.is_available(phase, distance):
			continue
		count += 1
		if rng.randi_range(1, count) == 1:
			chosen = attack.data
	return chosen


## Node names of the BossAttack children (the ids `find_attack` accepts).
func attack_ids() -> PackedStringArray:
	var ids: PackedStringArray = PackedStringArray()
	for attack: BossAttack in _attacks:
		ids.append(String(attack.name))
	return ids


## The attack data of the BossAttack child named `id`. Null if there is none.
func find_attack(id: String) -> AttackData:
	for attack: BossAttack in _attacks:
		if String(attack.name) == id:
			return attack.data
	return null


func enter(msg: Dictionary) -> void:
	_attack = msg.get(MSG_ATTACK, null) as AttackData
	_elapsed = 0.0
	_swinging = false
	_airborne = false
	if _attack == null:
		request(BossStates.RECOVER)
		return
	var events: AnimationEvents = boss.get_events()
	events.hitbox_enabled.connect(_on_events_hitbox_enabled)
	events.hitbox_disabled.connect(_on_events_hitbox_disabled)
	events.aoe_enabled.connect(_on_events_aoe_enabled)
	events.aoe_disabled.connect(_on_events_aoe_disabled)
	events.action_ended.connect(_on_events_action_ended)
	events.took_off.connect(_on_events_took_off)
	boss.play_anim(_attack.animation)
	var length: float = boss.model_animation_length(_attack.animation)
	_speed = _attack.move_distance / length if length > 0.0 else 0.0


func exit() -> void:
	var events: AnimationEvents = boss.get_events()
	_disconnect(events.hitbox_enabled, _on_events_hitbox_enabled)
	_disconnect(events.hitbox_disabled, _on_events_hitbox_disabled)
	_disconnect(events.aoe_enabled, _on_events_aoe_enabled)
	_disconnect(events.aoe_disabled, _on_events_aoe_disabled)
	_disconnect(events.action_ended, _on_events_action_ended)
	_disconnect(events.took_off, _on_events_took_off)
	if _airborne:
		boss.land()
		_airborne = false
	boss.deactivate_hitboxes()
	_attack = null


func physics_update(delta: float) -> void:
	if _attack == null:
		return
	_elapsed += delta
	var target: Node3D = boss.get_target()
	if _is_leap():
		_leap_update(target, delta)
	else:
		_swing_update(target, delta)


## Gap closers turn first, then move. Other attacks turn until the swing, then move.
func _swing_update(target: Node3D, delta: float) -> void:
	var gap_closer: bool = _attack.min_reach > 0.0
	var turning: bool = _elapsed < turn_time if gap_closer else not _swinging
	if turning and target != null:
		boss.turn_toward(target.global_position, delta)
	var moving: bool = _elapsed >= turn_time if gap_closer else _swinging
	if moving and boss.distance_to_target() > stop_distance:
		boss.move_forward(_speed, delta)


func _is_leap() -> bool:
	return _attack.leap_height > 0.0


## Turn on the ground, then fly forward at the speed set at takeoff.
func _leap_update(target: Node3D, delta: float) -> void:
	if _airborne:
		boss.move_forward(_speed, delta)
		return
	boss.stop()
	if target != null:
		boss.turn_toward(target.global_position, delta)


## Flight time from takeoff to impact (aoe_on). 0.0 when an event is missing.
func _flight_time() -> float:
	var takeoff: float = boss.model_event_time(_attack.animation, AnimationEvents.METHOD_TAKEOFF)
	var impact: float = boss.model_event_time(_attack.animation, AnimationEvents.METHOD_AOE_ON)
	if takeoff < 0.0 or impact <= takeoff:
		return 0.0
	return impact - takeoff


func _disconnect(sig: Signal, handler: Callable) -> void:
	if sig.is_connected(handler):
		sig.disconnect(handler)


func _on_events_hitbox_enabled() -> void:
	_swinging = true
	boss.activate_hitbox(_attack)


func _on_events_hitbox_disabled() -> void:
	boss.deactivate_hitbox()


func _on_events_took_off() -> void:
	if _attack == null or not _is_leap():
		return
	var flight: float = _flight_time()
	if flight <= 0.0:
		push_warning("BossAttackState: '%s' needs takeoff and aoe_on events." % _attack.animation)
		return
	_speed = maxf(boss.distance_to_target() - stop_distance, 0.0) / flight
	boss.launch(LeapArc.launch_speed(_attack.leap_height, flight),
			LeapArc.gravity(_attack.leap_height, flight))
	_airborne = true


func _on_events_aoe_enabled() -> void:
	if _airborne:
		boss.land()
		_airborne = false
	boss.activate_aoe(_attack)


func _on_events_aoe_disabled() -> void:
	boss.deactivate_aoe()


func _on_events_action_ended() -> void:
	request(BossStates.RECOVER)
