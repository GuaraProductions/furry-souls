class_name BossTestArena
extends AreaPrincipal
## Dev arena for the boss fight: a flat floor, the player and the boss. No fog gate.
## Run game/level/test/boss_test.tscn (F6). It loads this level through Main.
## The fight starts at once, and starts again after each player death.

@export_group("Boss test")
## Start the encounter at once (no fog gate).
@export var auto_start: bool = true
## Boss health ratio at the start of each try. At or below the phase threshold
## (0.5 by default), the boss does the phase shift at once: use it to test phase 2.
@export_range(0.05, 1.0, 0.05) var boss_start_health_ratio: float = 1.0


func _ready() -> void:
	super._ready()
	if area_state == null or encounter == null:
		return
	area_state.reset_requested.connect(_on_test_area_state_reset_requested)
	_start_try.call_deferred()


func _exit_tree() -> void:
	super._exit_tree()
	if area_state != null and area_state.reset_requested.is_connected(
			_on_test_area_state_reset_requested):
		area_state.reset_requested.disconnect(_on_test_area_state_reset_requested)


func _start_try() -> void:
	if not is_instance_valid(self) or encounter.is_defeated():
		return
	if auto_start:
		encounter.start()
	var stats: CharacterStats = _boss.stats
	if stats != null and boss_start_health_ratio < 1.0:
		stats.health = stats.max_health * boss_start_health_ratio


func _on_test_area_state_reset_requested() -> void:
	# Deferred: the boss and its HealthComponent reset on the same signal.
	_start_try.call_deferred()
