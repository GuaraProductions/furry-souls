class_name BossAttackState
extends BossState
## Plays one attack. The hit windows come from the animation events.
## Gap closers (min_reach > 0) turn during the wind-up, then move forward.

const MSG_ATTACK: StringName = &"attack"
## Seconds of wind-up in which a gap closer still turns toward the target.
const TURN_TIME: float = 0.4
## A gap closer stops moving when it is this close to the target.
const STOP_DISTANCE: float = 1.5

var _attack: AttackData
var _elapsed: float = 0.0
var _swinging: bool = false
var _speed: float = 0.0


func enter(msg: Dictionary) -> void:
	_attack = msg.get(MSG_ATTACK, null) as AttackData
	_elapsed = 0.0
	_swinging = false
	if _attack == null:
		request(BossStates.RECOVER)
		return
	var events: AnimationEvents = boss.get_events()
	events.hitbox_enabled.connect(_on_events_hitbox_enabled)
	events.hitbox_disabled.connect(_on_events_hitbox_disabled)
	events.aoe_enabled.connect(_on_events_aoe_enabled)
	events.aoe_disabled.connect(_on_events_aoe_disabled)
	events.action_ended.connect(_on_events_action_ended)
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
	boss.deactivate_hitboxes()
	_attack = null


func physics_update(delta: float) -> void:
	if _attack == null:
		return
	_elapsed += delta
	var target: Node3D = boss.get_target()
	var gap_closer: bool = _attack.min_reach > 0.0
	var turning: bool = _elapsed < TURN_TIME if gap_closer else not _swinging
	if turning and target != null:
		boss.turn_toward(target.global_position, delta)
	var moving: bool = _elapsed >= TURN_TIME if gap_closer else _swinging
	if moving and boss.distance_to_target() > STOP_DISTANCE:
		boss.move_forward(_speed, delta)


func _disconnect(sig: Signal, handler: Callable) -> void:
	if sig.is_connected(handler):
		sig.disconnect(handler)


func _on_events_hitbox_enabled() -> void:
	_swinging = true
	boss.activate_hitbox(_attack)


func _on_events_hitbox_disabled() -> void:
	boss.deactivate_hitbox()


func _on_events_aoe_enabled() -> void:
	boss.activate_aoe(_attack)


func _on_events_aoe_disabled() -> void:
	boss.deactivate_aoe()


func _on_events_action_ended() -> void:
	request(BossStates.RECOVER)
