extends GutBaseTest
## Name matching, spawn rules, log state and freeze of the world console commands.

var _shown: Array[StringName] = []


func before_each() -> void:
	_shown = []


func after_each() -> void:
	GameLogger.reset_levels()


func test_resolve_name_prefers_an_exact_match_ignoring_case() -> void:
	var names: PackedStringArray = PackedStringArray(["Boss", "BossMarker", "EnemyB1"])
	assert_eq(DevWorldCommands.resolve_name(names, "boss"), "Boss")


func test_resolve_name_accepts_a_unique_prefix_only() -> void:
	var names: PackedStringArray = PackedStringArray(["EnemyB1", "EnemyB2", "MarkerNevoa"])
	assert_eq(DevWorldCommands.resolve_name(names, "mark"), "MarkerNevoa")
	assert_eq(DevWorldCommands.resolve_name(names, "enemy"), "")
	assert_eq(DevWorldCommands.resolve_name(names, "zzz"), "")


func test_parse_spawn_defaults_to_one_and_bounds_the_count() -> void:
	assert_eq(DevWorldCommands.parse_spawn(PackedStringArray(["enemy_basic"])), 1)
	assert_eq(DevWorldCommands.parse_spawn(PackedStringArray(["enemy_basic", "3"])), 3)
	assert_eq(DevWorldCommands.parse_spawn(PackedStringArray(["enemy_basic", "0"])), 0)
	assert_eq(DevWorldCommands.parse_spawn(PackedStringArray(["enemy_basic", "99"])), 0)
	assert_eq(DevWorldCommands.parse_spawn(PackedStringArray(["dragon"])), 0)
	assert_eq(DevWorldCommands.parse_spawn(PackedStringArray()), 0)


func test_spawn_offsets_are_centered_in_front() -> void:
	var offsets: Array[Vector3] = DevWorldCommands.spawn_offsets(3)
	assert_eq(offsets.size(), 3)
	assert_almost_eq(offsets[0].x + offsets[2].x, 0.0, 0.001)
	assert_eq(offsets[1].z, -DevWorldCommands.SPAWN_DISTANCE)


func test_time_scale_is_clamped() -> void:
	assert_eq(DevWorldCommands.clamp_time_scale(0.0), DevWorldCommands.MIN_TIME_SCALE)
	assert_eq(DevWorldCommands.clamp_time_scale(100.0), DevWorldCommands.MAX_TIME_SCALE)
	assert_eq(DevWorldCommands.clamp_time_scale(0.5), 0.5)


func test_arrival_point_stands_in_front_of_a_body_and_on_a_marker() -> void:
	var marker: Marker3D = add_child_autofree(Marker3D.new())
	marker.global_position = Vector3(5.0, 1.0, 5.0)
	var marker_point: Vector3 = DevWorldCommands.arrival_point(marker)
	assert_almost_eq(marker_point.x, 5.0, 0.001)
	var body: Node3D = add_child_autofree(Node3D.new())
	var in_front: Vector3 = DevWorldCommands.arrival_point(body)
	assert_almost_eq(in_front.z, -DevWorldCommands.FRONT_DISTANCE, 0.001)


func test_should_show_warnings_and_errors_always_and_others_by_category() -> void:
	assert_true(DevWorldCommands.should_show(LogEntry.Level.WARN, LogCategory.AI, _shown))
	assert_false(DevWorldCommands.should_show(LogEntry.Level.INFO, LogCategory.AI, _shown))
	_shown.append(LogCategory.AI)
	assert_true(DevWorldCommands.should_show(LogEntry.Level.INFO, LogCategory.AI, _shown))


func test_log_set_changes_the_level_and_shows_the_category() -> void:
	DevWorldCommands.log_set(PackedStringArray(["ai", "debug"]), _shown)
	assert_eq(GameLogger.level_of(LogCategory.AI), LogEntry.Level.DEBUG)
	assert_true(_shown.has(LogCategory.AI))
	DevWorldCommands.log_set(PackedStringArray(["ai", "off"]), _shown)
	assert_eq(GameLogger.level_of(LogCategory.AI), LogEntry.Level.INFO)
	assert_false(_shown.has(LogCategory.AI))


func test_log_set_all_covers_every_category() -> void:
	DevWorldCommands.log_set(PackedStringArray(["all", "warn"]), _shown)
	assert_eq(_shown.size(), LogCategory.ALL.size())
	assert_eq(GameLogger.level_of(LogCategory.BOSS), LogEntry.Level.WARN)


func test_log_set_rejects_an_unknown_category_or_level() -> void:
	var lines: PackedStringArray = DevWorldCommands.log_set(PackedStringArray(["nope", "info"]), _shown)
	assert_string_contains(lines[0], "no category")
	lines = DevWorldCommands.log_set(PackedStringArray(["ai", "loud"]), _shown)
	assert_string_contains(lines[0], "unknown level")
	assert_true(_shown.is_empty())


func test_set_frozen_disables_and_restores_the_nodes() -> void:
	var node: Node = add_child_autofree(Node.new())
	var nodes: Array[Node] = [node]
	DevWorldCommands.set_frozen(nodes, true)
	assert_eq(node.process_mode, Node.PROCESS_MODE_DISABLED)
	DevWorldCommands.set_frozen(nodes, false)
	assert_eq(node.process_mode, Node.PROCESS_MODE_INHERIT)


func test_state_of_reads_the_state_machine_or_gives_empty() -> void:
	var body: Node = add_child_autofree(Node.new())
	assert_eq(DevWorldCommands.state_of(body), "")
	var machine: StateMachine = StateMachine.new()
	machine.name = DevWorldCommands.STATE_MACHINE_NAME
	body.add_child(machine)
	assert_eq(DevWorldCommands.state_of(body), "")
