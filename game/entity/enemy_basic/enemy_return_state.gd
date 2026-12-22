class_name EnemyReturnState
extends EnemyState
## The target died or left the influence area. Walk back home, then go Idle.

## Flat distance to home at which the walk ends.
@export_range(0.05, 2.0, 0.05) var arrive_distance: float = 0.3
## Health restored each physics frame during the walk.
@export_range(0.0, 50.0, 0.5) var heal_amount: float = 2.0


func enter(_msg: Dictionary) -> void:
	enemy.play_anim(AnimNames.JOG)


func physics_update(delta: float) -> void:
	if enemy.can_engage_target():
		request(EnemyBasicStates.CHASE)
		return
	if enemy.distance_to_home() <= arrive_distance:
		enemy.move_forward(0.0, delta)
		request(EnemyBasicStates.IDLE)
		return
	enemy.heal(heal_amount)
	enemy.turn_toward(enemy.home_position(), delta)
	enemy.move_forward(enemy.stats.jog_speed, delta)
