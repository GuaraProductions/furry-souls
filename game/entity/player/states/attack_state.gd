class_name AttackState
extends ActionState
## Base of the light and heavy attacks. The hit window comes from the animation events.

const MOVE_PORTION: float = 0.5

var _attack: AttackData
var _time: float = 0.0
var _duration: float = 0.0


## Subclasses return the attack to play.
func _select_attack(_msg: Dictionary) -> AttackData:
	return null


func enter(msg: Dictionary) -> void:
	super.enter(msg)
	_attack = _select_attack(msg)
	if _attack == null:
		push_warning("AttackState '%s': no attack data." % name)
		request(PlayerStates.IDLE)
		return
	player.stamina.spend(_attack.stamina_cost)
	player.snap_face(_facing())
	_time = 0.0
	_duration = _model.animation_length(_attack.animation)
	_bind(_events.hitbox_enabled, _on_hitbox_enabled)
	_bind(_events.hitbox_disabled, _on_hitbox_disabled)
	_play(_attack.animation)


func exit() -> void:
	super.exit()
	player.hitbox.deactivate()


func physics_update(delta: float) -> void:
	super.physics_update(delta)
	if _attack == null:
		return
	_time += delta
	var window: float = _duration * MOVE_PORTION
	if window > 0.0 and _time < window:
		var forward: Vector3 = -player.global_basis.z
		player.velocity.x = forward.x * _attack.move_distance / window
		player.velocity.z = forward.z * _attack.move_distance / window


## Toward the target, else the move direction, else forward.
func _facing() -> Vector3:
	if player.has_lock():
		return player.lock_direction()
	var direction: Vector3 = player.move_direction()
	return direction if not direction.is_zero_approx() else -player.global_basis.z


func _on_hitbox_enabled() -> void:
	player.hitbox.activate(_attack)


func _on_hitbox_disabled() -> void:
	player.hitbox.deactivate()
