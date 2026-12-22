class_name EnemyAttackState
extends EnemyState
## Orchestrates one basic enemy attack. The attacks are the EnemyAttack children of
## this node, each owning its movement and hitbox behavior.

#region Constants & Signals
const MSG_ATTACK: StringName = &"attack"
#endregion

#region State
var _attacks: Array[EnemyAttack] = []
var _current: EnemyAttack
var _last: EnemyAttack
#endregion


#region Lifecycle
func _ready() -> void:
	for child: Node in get_children():
		if child is EnemyAttack:
			_attacks.append(child)
	if _attacks.is_empty():
		push_warning("EnemyAttackState '%s': no EnemyAttack children." % name)


func enter(msg: Dictionary) -> void:
	_current = msg.get(MSG_ATTACK, null) as EnemyAttack
	if _current == null:
		_current = choose_attack(enemy.distance_to_target(), enemy.get_rng())
	if _current == null or _current.data == null:
		_current = null
		request(EnemyBasicStates.CHASE)
		return
	var events: AnimationEvents = enemy.get_events()
	events.hitbox_enabled.connect(_on_events_hitbox_enabled)
	events.hitbox_disabled.connect(_on_events_hitbox_disabled)
	events.recovery_started.connect(_on_events_recovery_started)
	events.action_ended.connect(_on_events_action_ended)
	_last = _current
	_current.begin(enemy)


func exit() -> void:
	var events: AnimationEvents = enemy.get_events()
	_disconnect(events.hitbox_enabled, _on_events_hitbox_enabled)
	_disconnect(events.hitbox_disabled, _on_events_hitbox_disabled)
	_disconnect(events.recovery_started, _on_events_recovery_started)
	_disconnect(events.action_ended, _on_events_action_ended)
	if _current != null:
		_current.end(enemy)
	else:
		enemy.deactivate_hitbox()
	_current = null


func physics_update(delta: float) -> void:
	if _current == null:
		return
	_current.physics_update(enemy, delta)
#endregion


#region Public API
## Random attack among the ones that reach `distance`. Null if none reach it.
## A `crowded` enemy uses an answer to crowding, when one reaches the target.
func choose_attack(distance: float, rng: RandomNumberGenerator, crowded: bool = false) -> EnemyAttack:
	var answer: EnemyAttack = _pick(distance, rng, true) if crowded else null
	return answer if answer != null else _pick(distance, rng, false)


## The longest reach among the attacks.
func max_reach() -> float:
	var best: float = 0.0
	for attack: EnemyAttack in _attacks:
		best = maxf(best, attack.reach())
	return best


## The attack for a broken guard: reaches `distance` and lands within `time_left` seconds.
## The fastest one wins, but not the one that plays now: a clip cannot blend with itself.
## Null if none is fast enough.
func choose_punish(distance: float, time_left: float) -> EnemyAttack:
	var best: EnemyAttack = null
	var best_time: float = time_left
	for attack: EnemyAttack in _attacks:
		if not attack.punishes_guard_break or attack == _last or not attack.data.in_range(distance):
			continue
		var hit_time: float = enemy.get_model().swing_window(attack.data.animation).x
		if hit_time < best_time:
			best = attack
			best_time = hit_time
	return best


## False while the attack still has strikes to give.
func is_swing_over() -> bool:
	return _current == null or enemy.get_model().current_position() >= enemy.get_model().swing_window(_current.data.animation).y
#endregion


#region Helpers
## Reservoir sampling: one pass, no array allocation.
func _pick(distance: float, rng: RandomNumberGenerator, when_crowded: bool) -> EnemyAttack:
	var chosen: EnemyAttack = null
	var count: int = 0
	for attack: EnemyAttack in _attacks:
		if attack.when_crowded != when_crowded or not attack.is_available(distance):
			continue
		count += 1
		if rng.randi_range(1, count) == 1:
			chosen = attack
	return chosen


func _disconnect(sig: Signal, handler: Callable) -> void:
	if sig.is_connected(handler):
		sig.disconnect(handler)
#endregion


#region Signal Handlers
func _on_events_hitbox_enabled() -> void:
	if _current != null:
		_current.on_hitbox_enabled(enemy)


func _on_events_hitbox_disabled() -> void:
	if _current != null:
		_current.on_hitbox_disabled(enemy)


func _on_events_recovery_started() -> void:
	request(EnemyBasicStates.RECOVER)


## Fallback for an animation without the recovery event.
func _on_events_action_ended() -> void:
	request(EnemyBasicStates.RECOVER)
#endregion
