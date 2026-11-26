class_name BossIdleState
extends BossState
## Stands still until the encounter is active.


func enter(_msg: Dictionary) -> void:
	boss.play_anim(AnimNames.IDLE)


func physics_update(_delta: float) -> void:
	if boss.encounter != null and boss.encounter.is_active():
		request(BossStates.CHASE)
