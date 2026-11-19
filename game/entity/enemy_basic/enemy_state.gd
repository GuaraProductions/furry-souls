class_name EnemyState
extends State
## Base of the basic enemy states. `enemy` is the scene root.

var enemy: EnemyBasic:
	get:
		if enemy == null:
			enemy = owner as EnemyBasic
		return enemy
