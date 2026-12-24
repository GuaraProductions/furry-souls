class_name DrinkState
extends ActionState
## Player.try_action spends the flask charge. The heal comes on `heal_reached`.


func enter(msg: Dictionary) -> void:	
	super.enter(msg)
	_bind(_events.heal_reached, _on_heal_reached)
	_play(AnimNames.DRINK)


func physics_update(delta: float) -> void:
	super.physics_update(delta)
	player.apply_move(player.stats.heal_walk_speed, delta)
	player.face_default(delta)


func _on_heal_reached() -> void:
	player.health.heal(player.stats.flask_heal)
