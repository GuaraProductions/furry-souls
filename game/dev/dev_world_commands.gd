# gdlint:ignore-file:file-length
class_name DevWorldCommands
extends RefCounted
## Console commands on the level: teleport, find, kill, spawn, rest, time and log.
## Level nodes are found by type, because the level does not expose its children.

#region Constants & Signals
const ENEMY_SCENE_UID: String = "uid://d3gui7ssa02pr"
const STATE_MACHINE_NAME: String = "StateMachine"
const ALL: String = "all"
const OFF: String = "off"
const TAIL: String = "tail"
const SPAWN_NAME_FORMAT: String = "EnemySpawn%d"
const SPAWN_NAME_KIND: String = "enemy_basic"
const SPAWN_DISTANCE: float = 3.0
const SPAWN_SPACING: float = 1.5
const MAX_SPAWN: int = 10
## Distance in front of a body (boss, enemy, fog) where `goto` puts the player.
const FRONT_DISTANCE: float = 6.0
const LIFT: float = 0.3
const MIN_TIME_SCALE: float = 0.05
const MAX_TIME_SCALE: float = 4.0
const DEFAULT_TAIL: int = 20
#endregion


#region Static Helpers
static func is_target(node: Node) -> bool:
	## A level node `goto`, `find` and `kill` can name.
	return node is Marker3D or node is EnemyBasic or node is Boss or node is FogGate


static func target_nodes(level: Node) -> Array[Node3D]:
	var found: Array[Node3D] = []
	for child: Node in level.get_children():
		if is_target(child):
			found.append(child as Node3D)
	return found


static func target_names(level: Node) -> PackedStringArray:
	var names: PackedStringArray = PackedStringArray()
	for node: Node3D in target_nodes(level):
		names.append(String(node.name))
	return names


static func resolve_name(names: PackedStringArray, text: String) -> String:
	## The name that `text` means: an exact match, else the only name that starts
	## with it (ignoring case). "" when there is none or more than one.
	var lowered: String = text.to_lower()
	var starts: PackedStringArray = PackedStringArray()
	for name: String in names:
		if name.to_lower() == lowered:
			return name
		if name.to_lower().begins_with(lowered):
			starts.append(name)
	return starts[0] if starts.size() == 1 else ""


static func find_target(level: Node, text: String) -> Node3D:
	var name: String = resolve_name(target_names(level), text)
	if name.is_empty():
		return null
	return level.get_node_or_null(NodePath(name)) as Node3D


static func arrival_point(target: Node3D) -> Vector3:
	## Markers: their own place. Bodies and fog: in front of them.
	if target is Marker3D:
		return target.global_position + Vector3.UP * LIFT
	return target.global_position - target.global_basis.z * FRONT_DISTANCE + Vector3.UP * LIFT


static func spawn_offsets(count: int) -> Array[Vector3]:
	## Local offsets (x right, z forward is negative) of `count` enemies in a row.
	var offsets: Array[Vector3] = []
	for index: int in count:
		var side: float = (index - (count - 1) * 0.5) * SPAWN_SPACING
		offsets.append(Vector3(side, 0.0, -SPAWN_DISTANCE))
	return offsets


static func parse_spawn(arguments: PackedStringArray) -> int:
	## The enemy count of `spawn enemy_basic [n]`, or 0 when invalid.
	if arguments.is_empty() or arguments[0].to_lower() != SPAWN_NAME_KIND:
		return 0
	if arguments.size() == 1:
		return 1
	if arguments.size() > 2 or not arguments[1].is_valid_int():
		return 0
	var count: int = arguments[1].to_int()
	return count if count >= 1 and count <= MAX_SPAWN else 0


static func clamp_time_scale(value: float) -> float:
	return clampf(value, MIN_TIME_SCALE, MAX_TIME_SCALE)


static func state_of(body: Node) -> String:
	## Current state name of an entity, "" when it has no state machine.
	var machine: StateMachine = body.find_child(STATE_MACHINE_NAME, true, false) as StateMachine
	return "" if machine == null else String(machine.current_name())


static func set_frozen(nodes: Array[Node], frozen: bool) -> void:
	## A frozen node stops its physics, animation and AI.
	for node: Node in nodes:
		if is_instance_valid(node):
			node.process_mode = Node.PROCESS_MODE_DISABLED if frozen else Node.PROCESS_MODE_INHERIT


static func should_show(level: int, category: StringName, shown: Array[StringName]) -> bool:
	## The console shows every WARN and ERROR, and the categories turned on with `log`.
	return level >= LogEntry.Level.WARN or shown.has(category)


static func log_levels(shown: Array[StringName]) -> PackedStringArray:
	var lines: PackedStringArray = PackedStringArray()
	for category: StringName in LogCategory.ALL:
		lines.append("log: %-7s %-5s %s" % [
			category,
			LogEntry.level_name(GameLogger.level_of(category)),
			"(shown)" if shown.has(category) else "",
		])
	return lines


static func log_set(arguments: PackedStringArray, shown: Array[StringName]) -> PackedStringArray:
	## `log <cat|all> <level|off>`: changes the level and updates `shown`.
	var targets: Array[StringName] = []
	if arguments[0].to_lower() == ALL:
		targets.assign(LogCategory.ALL)
	elif LogCategory.ALL.has(StringName(arguments[0].to_lower())):
		targets.append(StringName(arguments[0].to_lower()))
	else:
		return PackedStringArray(["log: no category '%s' (%s)" % [arguments[0], ", ".join(LogCategory.ALL)]])
	var off: bool = arguments[1].to_lower() == OFF
	var level: int = LogEntry.Level.INFO if off else LogEntry.parse_level(arguments[1])
	if level < 0:
		return PackedStringArray(["log: unknown level '%s' (debug, info, warn, error, off)" % arguments[1]])
	for category: StringName in targets:
		GameLogger.set_level(category, level as LogEntry.Level)
		if off:
			shown.erase(category)
		elif not shown.has(category):
			shown.append(category)
	return PackedStringArray(["log: %s %s" % [arguments[0].to_lower(), arguments[1].to_lower()]])


static func log_tail(arguments: PackedStringArray) -> PackedStringArray:
	var count: int = DEFAULT_TAIL
	if arguments.size() > 1 and arguments[1].is_valid_int():
		count = clampi(arguments[1].to_int(), 1, LogService.BUFFER_SIZE)
	return GameLogger.tail_lines(count)


static func goto(player: Player, level: Node, arguments: PackedStringArray) -> PackedStringArray:
	if arguments.size() != 1:
		return PackedStringArray(["goto: usage: goto <target> (Tab lists them)"])
	var target: Node3D = find_target(level, arguments[0])
	if target == null:
		return PackedStringArray(["goto: no unique target '%s' (find lists them)" % arguments[0]])
	player.global_position = arrival_point(target)
	player.velocity = Vector3.ZERO
	if not target is Marker3D:
		player.snap_face(target.global_position - player.global_position)
	return DevPlayerCommands.getpos(player)


static func find(level: Node, arguments: PackedStringArray) -> PackedStringArray:
	var text: String = " ".join(arguments).to_lower()
	var lines: PackedStringArray = PackedStringArray()
	for node: Node3D in target_nodes(level):
		if String(node.name).to_lower().contains(text):
			var position: Vector3 = node.global_position
			lines.append("%s  (%.1f %.1f %.1f)" % [node.name, position.x, position.y, position.z])
	if lines.is_empty():
		lines.append("find: nothing matches '%s'" % text)
	return lines


static func kill(level: Node, arguments: PackedStringArray) -> PackedStringArray:
	if arguments.size() != 1:
		return PackedStringArray(["kill: usage: kill <target|all>"])
	var victims: Array[Node3D] = []
	if arguments[0].to_lower() == ALL:
		for node: Node3D in target_nodes(level):
			if node is EnemyBasic or node is Boss:
				victims.append(node)
	else:
		var target: Node3D = find_target(level, arguments[0])
		if target is EnemyBasic or target is Boss:
			victims.append(target)
	if victims.is_empty():
		return PackedStringArray(["kill: no enemy or boss named '%s'" % arguments[0]])
	for victim: Node3D in victims:
		if victim is Boss:
			(victim as Boss).kill()
		else:
			(victim as EnemyBasic).kill()
	return PackedStringArray(["kill: %d killed" % victims.size()])


static func spawn(player: Player, level: Node3D, arguments: PackedStringArray) -> PackedStringArray:
	var count: int = parse_spawn(arguments)
	if count == 0:
		return PackedStringArray(["spawn: usage: spawn %s [1 to %d]" % [SPAWN_NAME_KIND, MAX_SPAWN]])
	var scene: PackedScene = load(ENEMY_SCENE_UID) as PackedScene
	var to_level: Transform3D = level.global_transform.affine_inverse()
	var facing: Basis = player.global_basis * Basis(Vector3.UP, PI)
	for offset: Vector3 in spawn_offsets(count):
		var enemy: EnemyBasic = scene.instantiate() as EnemyBasic
		# A copy of the stats: the .tres is shared, and each enemy needs its own health.
		enemy.stats = enemy.stats.duplicate() as CharacterStats
		enemy.name = SPAWN_NAME_FORMAT % level.get_child_count()
		enemy.transform = to_level * Transform3D(facing, player.global_transform * offset)
		level.add_child(enemy)
	return PackedStringArray(["spawn: %d %s" % [count, SPAWN_NAME_KIND]])


static func rest(area_state: AreaState) -> PackedStringArray:
	if area_state == null:
		return PackedStringArray(["rest: the level has no area_state"])
	area_state.request_reset()
	return PackedStringArray(["rest: area reset"])


static func timescale(arguments: PackedStringArray) -> PackedStringArray:
	if arguments.is_empty():
		return PackedStringArray(["timescale: %.2f" % Engine.time_scale])
#endregion
	if arguments.size() != 1 or not arguments[0].is_valid_float():
		return PackedStringArray(["timescale: usage: timescale <%.2f to %.0f>" % [
			MIN_TIME_SCALE, MAX_TIME_SCALE]])
	Engine.time_scale = clamp_time_scale(arguments[0].to_float())
	return PackedStringArray(["timescale: %.2f" % Engine.time_scale])
#endregion
