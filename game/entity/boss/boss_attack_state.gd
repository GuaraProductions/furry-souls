class_name BossAttackState
extends BossState
## Orchestrates one boss attack. The attacks are the BossAttack children of this node,
## each owning its movement and animation event behavior.

#region Constants & Signals
const MSG_ATTACK: StringName = &"attack"
#endregion

#region State
var _attacks: Array[BossAttack] = []
var _current: BossAttack
var _last: BossAttack
## The last answer to crowding. The next one is another one, when there is one.
var _last_answer: BossAttack
#endregion


#region Lifecycle
func _ready() -> void:
	for child: Node in get_children():
		if child is BossAttack:
			_attacks.append(child)
	if _attacks.is_empty():
		push_warning("BossAttackState '%s': no BossAttack children." % name)


func enter(msg: Dictionary) -> void:
	_current = msg.get(MSG_ATTACK, null) as BossAttack
	if _current == null or _current.data == null:
		_current = null
		request(BossStates.RECOVER)
		return
	var events: AnimationEvents = boss.get_events()
	events.hitbox_enabled.connect(_on_events_hitbox_enabled)
	events.hitbox_disabled.connect(_on_events_hitbox_disabled)
	events.aoe_enabled.connect(_on_events_aoe_enabled)
	events.aoe_disabled.connect(_on_events_aoe_disabled)
	events.recovery_started.connect(_on_events_recovery_started)
	events.action_ended.connect(_on_events_action_ended)
	events.took_off.connect(_on_events_took_off)
	_last = _current
	_current.begin(boss)


func exit() -> void:
	var events: AnimationEvents = boss.get_events()
	_disconnect(events.hitbox_enabled, _on_events_hitbox_enabled)
	_disconnect(events.hitbox_disabled, _on_events_hitbox_disabled)
	_disconnect(events.aoe_enabled, _on_events_aoe_enabled)
	_disconnect(events.aoe_disabled, _on_events_aoe_disabled)
	_disconnect(events.recovery_started, _on_events_recovery_started)
	_disconnect(events.action_ended, _on_events_action_ended)
	_disconnect(events.took_off, _on_events_took_off)
	if _current != null:
		_current.end(boss)
	else:
		boss.deactivate_hitboxes()
	_current = null


func physics_update(delta: float) -> void:
	if _current == null:
		return
	_current.physics_update(boss, delta)
#endregion


#region Public API
## A random attack of `phase` that reaches `distance`. Null if none does.
## A `crowded` boss uses an answer to crowding, when one reaches the target.
func choose_attack(
	phase: int, distance: float, rng: RandomNumberGenerator, crowded: bool = false
) -> BossAttack:
	var answer: BossAttack = null
	if crowded:
		answer = _pick(phase, distance, rng, true, _last_answer)
		if answer == null and _last_answer != null and _last_answer.is_available(phase, distance):
			answer = _last_answer
	if answer == null:
		return _pick(phase, distance, rng, false)
	_last_answer = answer
	return answer


## Node names of the BossAttack children (the ids `find_attack` accepts).
func attack_ids() -> PackedStringArray:
	var ids: PackedStringArray = PackedStringArray()
	for attack: BossAttack in _attacks:
		ids.append(String(attack.name))
	return ids


## The BossAttack child named `id`. Null if there is none.
func find_attack(id: String) -> BossAttack:
	for attack: BossAttack in _attacks:
		if String(attack.name) == id:
			return attack
	return null


## The attack for a broken guard: reaches `distance` and lands within `time_left` seconds.
## The fastest one wins, but not the one that plays now: a clip cannot blend with itself.
## Null if none is fast enough.
func choose_punish(distance: float, time_left: float) -> BossAttack:
	var best: BossAttack = null
	var best_time: float = time_left
	for attack: BossAttack in _attacks:
		if not attack.punishes_guard_break or attack == _last or not attack.data.in_range(distance):
			continue
		var hit_time: float = boss.model_swing_window(attack.data.animation).x
		if hit_time < best_time:
			best = attack
			best_time = hit_time
	return best


## False while the attack still has strikes to give.
func is_swing_over() -> bool:
	return _current == null or boss.model_position() >= boss.model_swing_window(_current.data.animation).y
#endregion


#region Helpers
## Reservoir sampling: one pass, no array allocation (Chase calls this each frame).
func _pick(
	phase: int, distance: float, rng: RandomNumberGenerator, when_crowded: bool, skipped: BossAttack = null
) -> BossAttack:
	var chosen: BossAttack = null
	var count: int = 0
	for attack: BossAttack in _attacks:
		if attack == skipped or attack.when_crowded != when_crowded or not attack.is_available(phase, distance):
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
		_current.on_hitbox_enabled(boss)


func _on_events_hitbox_disabled() -> void:
	if _current != null:
		_current.on_hitbox_disabled(boss)


func _on_events_took_off() -> void:
	if _current != null:
		_current.on_took_off(boss)


func _on_events_aoe_enabled() -> void:
	if _current != null:
		_current.on_aoe_enabled(boss)


func _on_events_aoe_disabled() -> void:
	if _current != null:
		_current.on_aoe_disabled(boss)


func _on_events_recovery_started() -> void:
	request(BossStates.RECOVER)


## Fallback for an animation without the recovery event.
func _on_events_action_ended() -> void:
	request(BossStates.RECOVER)
#endregion
