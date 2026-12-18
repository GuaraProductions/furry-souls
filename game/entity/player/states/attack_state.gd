class_name AttackState
extends ActionState
## Orchestrates one player attack. The attacks are the PlayerAttack children of this node.
## Chain attacks play in child order and loop. The sprint attack plays when the
## attack starts from Sprint. Each PlayerAttack owns its movement and event behavior.

#region State
var _chain: Array[PlayerAttack] = []
var _sprint_attack: PlayerAttack
var _current: PlayerAttack
#endregion


#region Lifecycle
func _ready() -> void:
	for child: Node in get_children():
		var attack: PlayerAttack = child as PlayerAttack
		if attack == null or attack.data == null:
			continue
		if attack.from_sprint:
			_sprint_attack = attack
		else:
			_chain.append(attack)
	if _chain.is_empty():
		push_warning("AttackState '%s': no PlayerAttack children in the chain." % name)


func enter(msg: Dictionary) -> void:
	super.enter(msg)
	_current = _select_attack(msg)
	if _current == null or _current.data == null:
		_current = null
		request(PlayerStates.IDLE)
		return
	player.stamina.spend(_current.data.stamina_cost)
	player.snap_face(_facing())
	_bind(_events.hitbox_enabled, _on_hitbox_enabled)
	_bind(_events.hitbox_disabled, _on_hitbox_disabled)
	_bind(_events.took_off, _on_took_off)
	_bind(_events.aoe_enabled, _on_aoe_enabled)
	_bind(_events.aoe_disabled, _on_aoe_disabled)
	_current.begin(player, _model)
	_play(_current.data.animation)


func exit() -> void:
	super.exit()
	if _current != null:
		_current.end(player)
	else:
		player.hitbox.deactivate()
		player.aoe_hitbox.deactivate()
	_current = null


func physics_update(delta: float) -> void:
	super.physics_update(delta)
	if _current == null:
		return
	_current.physics_update(player, delta)
#endregion


#region Public API
## The attack data that plays now. Null when the state is not active.
func current_attack() -> AttackData:
	return _current.data if _current != null else null
#endregion


#region Helpers
## The sprint attack when the message asks for it, else the chain attack of the step.
func _select_attack(msg: Dictionary) -> PlayerAttack:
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
#endregion


#region Signal Handlers
func _on_hitbox_enabled() -> void:
	if _current != null:
		_current.on_hitbox_enabled(player)


func _on_hitbox_disabled() -> void:
	if _current != null:
		_current.on_hitbox_disabled(player)


func _on_took_off() -> void:
	if _current != null:
		_current.on_took_off(player, _model)


func _on_aoe_enabled() -> void:
	if _current != null:
		_current.on_aoe_enabled(player)


func _on_aoe_disabled() -> void:
	if _current != null:
		_current.on_aoe_disabled(player)
#endregion
