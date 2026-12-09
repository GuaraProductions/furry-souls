class_name BossRecoverState
extends BossState
## Short pause after an attack. The boss is open here.

## Seconds of the pause.
@export_range(0.0, 5.0, 0.05) var recover_time: float = 0.8

var _left: float = 0.0


func enter(_msg: Dictionary) -> void:
	_left = recover_time
	boss.play_anim(AnimNames.IDLE)


func physics_update(delta: float) -> void:
	var target: Node3D = boss.get_target()
	if target != null:
		boss.turn_toward(target.global_position, delta)
	_left -= delta
	if _left <= 0.0:
		request(BossStates.CHASE)
