extends GutBaseTest
## The `boss` console command on a boss with a plain encounter.

const BOSS_SCENE_UID: String = "uid://bsbs6k3m9q2vz"

var _boss: Boss
var _encounter: BossEncounter


func before_each() -> void:
	_encounter = BossEncounter.new()
	_boss = (load(BOSS_SCENE_UID) as PackedScene).instantiate()
	_boss.stats = CharacterStats.new()
	_boss.moveset = BossMoveset.new()
	_boss.encounter = _encounter
	_boss.area_state = AreaState.new()
	_boss.target = add_child_autofree(Node3D.new())
	add_child_autofree(_boss)


func _run(text: String) -> PackedStringArray:
	return DevBossCommands.run(_boss, ConsoleCommandParser.tokens(text))


func test_phase_two_health_is_under_the_threshold_and_at_least_one() -> void:
	assert_lt(DevBossCommands.phase_two_health(300.0, 0.35) / 300.0, 0.35)
	assert_eq(DevBossCommands.phase_two_health(1.0, 0.05), 1.0)


func test_start_activates_the_encounter_once() -> void:
	_run("start")
	assert_true(_encounter.is_active())
	assert_string_contains(_run("start")[0], "already")


func test_phase_needs_an_active_encounter() -> void:
	var lines: PackedStringArray = _run("phase 2")
	assert_string_contains(lines[0], "not active")
	assert_eq(_boss.stats.health, _boss.stats.max_health)


func test_phase_two_puts_the_health_under_the_threshold() -> void:
	_run("start")
	_run("phase 2")
	assert_eq(_boss.moveset.phase_for_ratio(_boss.stats.health / _boss.stats.max_health), 2)


func test_hp_sets_the_health_inside_the_range_only() -> void:
	_run("hp 40")
	assert_eq(_boss.stats.health, 40.0)
	_run("hp 0")
	assert_eq(_boss.stats.health, 40.0)
	_run("hp abc")
	assert_eq(_boss.stats.health, 40.0)


func test_attack_forces_a_named_attack_and_refuses_others() -> void:
	_run("start")
	var ids: PackedStringArray = _boss.attack_ids()
	assert_false(ids.is_empty())
	assert_string_contains(_run("attack %s" % ids[0])[0], "attack %s" % ids[0])
	assert_string_contains(_run("attack Missing")[0], "no attack")


func test_unknown_subcommand_prints_the_usage() -> void:
	assert_eq(_run("dance")[0], DevBossCommands.USAGE)
	assert_eq(_run("")[0], DevBossCommands.USAGE)
