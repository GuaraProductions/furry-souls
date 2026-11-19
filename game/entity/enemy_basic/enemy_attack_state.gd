class_name EnemyAttackState
extends EnemyState
## Turns toward the target only during the wind-up (before hitbox_enabled).

var _attack: AttackData
var _swinging: bool = false
var _swing_speed: float = 0.0


## Random attack among the ones that reach `distance`. Null if none reach it.
static func choose_attack(distance: float, attacks: Array[AttackData],
		rng: RandomNumberGenerator) -> AttackData:
	var options: Array[AttackData] = []
	for attack: AttackData in attacks:
		if attack != null and attack.reach >= distance:
			options.append(attack)
	if options.is_empty():
		return null
	return options[rng.randi_range(0, options.size() - 1)]


func enter(_msg: Dictionary) -> void:
	_swinging = false
	_attack = choose_attack(enemy.distance_to_target(), enemy.weapon.light_attacks,
			enemy.get_rng())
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
