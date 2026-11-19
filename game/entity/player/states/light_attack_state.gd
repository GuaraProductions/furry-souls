class_name LightAttackState
extends AttackState


func _select_attack(msg: Dictionary) -> AttackData:
	var chain: Array[AttackData] = player.weapon.light_attacks
	if chain.is_empty():
		return null
	var step: int = msg.get(PlayerStates.KEY_STEP, 0)
	player.chain_step = step % chain.size()
	return chain[player.chain_step]
