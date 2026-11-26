class_name BossState
extends State
## Base of the boss states. `boss` is the scene root.

var boss: Boss:
	get:
		if boss == null:
			boss = owner as Boss
		return boss
