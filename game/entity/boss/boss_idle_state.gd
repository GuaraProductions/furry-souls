class_name BossIdleState
extends BossState
## Stands still until the encounter is active and the player is alive.


func enter(_msg: Dictionary) -> void:
	boss.stop()
	boss.play_anim(AnimNames.IDLE, CharacterModel.SETTLE_BLEND)


func physics_update(_delta: float) -> void:
	if boss.encounter != null and boss.encounter.is_active() and boss.has_living_target():
		request(BossStates.CHASE)
