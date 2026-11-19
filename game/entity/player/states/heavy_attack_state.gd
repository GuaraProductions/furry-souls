class_name HeavyAttackState
extends AttackState


func _select_attack(_msg: Dictionary) -> AttackData:
	return player.weapon.heavy_attack
