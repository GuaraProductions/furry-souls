class_name EnemyAttackState
extends EnemyState
## Turns toward the target only during the wind-up (before hitbox_enabled).
## The attacks are the EnemyAttack children of this node.

var _attacks: Array[EnemyAttack] = []
var _attack: AttackData
var _swinging: bool = false
var _swing_speed: float = 0.0


func _ready() -> void:
	for child: Node in get_children():
		if child is EnemyAttack:
			_attacks.append(child)
	if _attacks.is_empty():
		push_warning("EnemyAttackState '%s': no EnemyAttack children." % name)


## Random attack among the ones that reach `distance`. Null if none reach it.
## Reservoir sampling: one pass, no array allocation.
func choose_attack(distance: float, rng: RandomNumberGenerator) -> AttackData:
	var chosen: AttackData = null
	var count: int = 0
	for attack: EnemyAttack in _attacks:
		if not attack.is_available(distance):
			continue
		count += 1
		if rng.randi_range(1, count) == 1:
			chosen = attack.data
	return chosen


## The longest reach among the attacks.
func max_reach() -> float:
	var best: float = 0.0
	for attack: EnemyAttack in _attacks:
		best = maxf(best, attack.reach())
	return best


func enter(_msg: Dictionary) -> void:
	_swinging = false
	_attack = choose_attack(enemy.distance_to_target(), enemy.get_rng())
	if _attack == null:
		request(EnemyBasicStates.CHASE)
		return
	var events: AnimationEvents = enemy.get_events()
	events.hitbox_enabled.connect(_on_events_hitbox_enabled)
	events.hitbox_disabled.connect(_on_events_hitbox_disabled)
	events.action_ended.connect(_on_events_action_ended)
	enemy.play_anim(_attack.animation)
	var length: float = enemy.model_animation_length(_attack.animation)
	_swing_speed = _attack.move_distance / length if length > 0.0 else 0.0


func exit() -> void:
	var events: AnimationEvents = enemy.get_events()
	_disconnect(events.hitbox_enabled, _on_events_hitbox_enabled)
	_disconnect(events.hitbox_disabled, _on_events_hitbox_disabled)
	_disconnect(events.action_ended, _on_events_action_ended)
	enemy.deactivate_hitbox()
	_attack = null


func physics_update(delta: float) -> void:
	if _attack == null:
		return
	var target: Node3D = enemy.get_target()
	if not _swinging and target != null:
		enemy.turn_toward(target.global_position, delta)
	if _swinging:
		enemy.move_forward(_swing_speed, delta)


func _disconnect(sig: Signal, handler: Callable) -> void:
	if sig.is_connected(handler):
		sig.disconnect(handler)


func _on_events_hitbox_enabled() -> void:
	_swinging = true
	enemy.activate_hitbox(_attack)


func _on_events_hitbox_disabled() -> void:
	enemy.deactivate_hitbox()


func _on_events_action_ended() -> void:
	request(EnemyBasicStates.RECOVER)
