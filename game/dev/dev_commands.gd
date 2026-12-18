# gdlint:ignore-file:file-length
# gdlint:ignore-file:todo-comment
class_name DevCommands
extends Node
## Runs developer-console lines. Player, world and boss commands live in
## `DevPlayerCommands`, `DevWorldCommands` and `DevBossCommands`; this node owns the
## dispatch, `help`, `exec` scripts, the `log` state and the `bug` requests.

#region Constants & Signals
## A plain answer line; the console escapes it.
signal printed(text: String)
## BBCode from `ConsoleMarkup` (the `help` table).
signal printed_rich(bbcode: String)
## The owner records an issue report for `note` (the raw text after `bug`).
signal issue_requested(note: String)
## The owner lists the saved issue reports.
signal issues_listed

## Command ids come from `DevCommandId`; their help text only from `command_help`
## (set in dev_tools.tscn).
## Handled outside the `_cmd_<name>` methods: the console clears itself, and
## `bug` needs the raw line.
const BUILT_IN: Array[DevCommandId.Id] = [DevCommandId.Id.CLEAR, DevCommandId.Id.BUG, DevCommandId.Id.BUGS]
## Commands that run without a level.
const NO_LEVEL_COMMANDS: Array[DevCommandId.Id] = [
	DevCommandId.Id.HELP, DevCommandId.Id.EXEC, DevCommandId.Id.LOG, DevCommandId.Id.TIMESCALE,
]
## A command `x` runs the method `_cmd_x(arguments) -> PackedStringArray`.
const HANDLER_PREFIX: String = "_cmd_"
## `command_help` values are "<arguments> - <description>".
const HELP_SEPARATOR: String = " - "
## Columns of the `help` table.
const HELP_HEADER: PackedStringArray = ["command", "arguments", "description"]
const CFG_DIRS: PackedStringArray = ["user://cfg", "res://game/dev/cfg"]
const CFG_EXTENSION: String = "cfg"
const CFG_COMMENT: String = "//"
## Guards `exec` scripts that run each other in a loop.
const MAX_EXEC_DEPTH: int = 8
const BOSS_NODE: String = "Boss"
const LOG_TAIL: String = "tail"
const ISSUE_USAGE: String = "bug: usage: bug <note>"
const NO_LEVEL: String = "%s: no level (start the game first)"
const SPACE: String = " "
#endregion

#region Exports
## The one list of commands: name -> "<arguments> - <description>".
## To add a command, add an entry here and a `_cmd_<name>` method.
@export var command_help: Dictionary[String, String] = {}
#endregion

#region State
var _level: AreaPrincipal = null
## Log categories the console shows (set with `log`).
var _shown: Array[StringName] = []
var _frozen: bool = false
var _exec_depth: int = 0
#endregion


#region Static Helpers
static func raw_tail(line: String) -> String:
	## The text after the command word, as typed; only its edges are stripped.
	var text: String = line.strip_edges(true, false)
	var gap: int = text.find(SPACE)
	return "" if gap < 0 else text.substr(gap).strip_edges()


static func cfg_names() -> PackedStringArray:
	## Every script name in `CFG_DIRS`, without the extension.
	var names: PackedStringArray = PackedStringArray()
	for folder: String in CFG_DIRS:
		if not DirAccess.dir_exists_absolute(folder):
			continue
		for file: String in DirAccess.get_files_at(folder):
			if file.get_extension() == CFG_EXTENSION and not names.has(file.get_basename()):
				names.append(file.get_basename())
	names.sort()
	return names


static func read_cfg(cfg_name: String) -> PackedStringArray:
	## The command lines of a script (comments and blanks dropped); empty when missing.
	var lines: PackedStringArray = PackedStringArray()
	for folder: String in CFG_DIRS:
		var path: String = "%s/%s.%s" % [folder, cfg_name, CFG_EXTENSION]
		if not FileAccess.file_exists(path):
			continue
		for raw: String in FileAccess.get_file_as_string(path).split("\n"):
			var line: String = raw.strip_edges()
			if not line.is_empty() and not line.begins_with(CFG_COMMENT):
				lines.append(line)
		return lines
	return lines
#endregion


#region Lifecycle
func _ready() -> void:
	set_process(false)
	for command: String in missing_handlers():
		push_warning("DevCommands: '%s' has help but no %s%s method." % [command, HANDLER_PREFIX, command])
	for command: String in undocumented_handlers():
		push_warning("DevCommands: %s%s is not a DevCommandId." % [HANDLER_PREFIX, command])
	for command: String in help_mismatches():
		push_warning("DevCommands: '%s' is in DevCommandId or command_help, not both." % command)
#endregion


#region Public API
## Every command name, sorted.
func command_names() -> PackedStringArray:
	var names: PackedStringArray = PackedStringArray(command_help.keys())
	names.sort()
	return names


## The help line of a command, or "" for an unknown one.
func usage_of(command: String) -> String:
	if not command_help.has(command):
		return ""
	var parts: PackedStringArray = _help_parts(command)
	var signature: String = command if parts[0].is_empty() else "%s %s" % [command, parts[0]]
	if parts[1].is_empty():
		return signature
	return "%s%s%s" % [signature.rpad(_signature_width()), HELP_SEPARATOR, parts[1]]


## The `help` table (BBCode): one row per known command, in the given order.
func help_table(commands: PackedStringArray) -> String:
	var rows: Array[PackedStringArray] = []
	for command: String in commands:
		if not command_help.has(command):
			continue
		var parts: PackedStringArray = _help_parts(command)
		rows.append(PackedStringArray([
			ConsoleMarkup.color(ConsoleMarkup.escape(command), ConsoleMarkup.COLOR_ACCENT),
			ConsoleMarkup.color(ConsoleMarkup.escape(parts[0]), ConsoleMarkup.COLOR_ARGUMENT),
			ConsoleMarkup.escape(parts[1]),
		]))
	return ConsoleMarkup.table(HELP_HEADER, rows)


## Command ids without a handler method (built-in commands excluded).
func missing_handlers() -> PackedStringArray:
	var missing: PackedStringArray = PackedStringArray()
	for id: DevCommandId.Id in DevCommandId.Id.values():
		var command: String = DevCommandId.name_of(id)
		if not BUILT_IN.has(id) and not has_method(HANDLER_PREFIX + command):
			missing.append(command)
	return missing


## Handler methods whose name is not a command id.
func undocumented_handlers() -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	for method: Dictionary in get_method_list():
		var method_name: String = method["name"]
		if method_name.begins_with(HANDLER_PREFIX):
			var command: String = method_name.trim_prefix(HANDLER_PREFIX)
			if DevCommandId.parse(command) == DevCommandId.NONE:
				found.append(command)
	return found


## Names that are a command id without help, or help without a command id.
func help_mismatches() -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	for command: String in DevCommandId.all_names():
		if not command_help.has(command):
			found.append(command)
	for command: String in command_help:
		if DevCommandId.parse(command) == DevCommandId.NONE:
			found.append(command)
	return found


func bind(level: AreaPrincipal) -> void:
	_level = level


func argument_words() -> Dictionary[String, PackedStringArray]:
	## Tab words for the first argument of each command.
	var targets: PackedStringArray = PackedStringArray()
	if is_instance_valid(_level):
		targets = DevWorldCommands.target_names(_level)
	var categories: PackedStringArray = PackedStringArray([DevWorldCommands.ALL, LOG_TAIL])
	for category: StringName in LogCategory.ALL:
		categories.append(String(category))
	var words: Dictionary[String, PackedStringArray] = {
		DevCommandId.name_of(DevCommandId.Id.EXEC): cfg_names(),
		DevCommandId.name_of(DevCommandId.Id.GOTO): targets,
		DevCommandId.name_of(DevCommandId.Id.KILL): targets + PackedStringArray([DevWorldCommands.ALL]),
		DevCommandId.name_of(DevCommandId.Id.LOG): categories,
		DevCommandId.name_of(DevCommandId.Id.BOSS): DevBossCommands.subcommand_names(),
		DevCommandId.name_of(DevCommandId.Id.SPAWN): PackedStringArray([DevWorldCommands.SPAWN_NAME_KIND]),
		DevCommandId.name_of(DevCommandId.Id.HELP): command_names(),
	}
	return words


func shows_entry(entry: LogEntry) -> bool:
	## True when the console prints this log entry (see `log`).
	return DevWorldCommands.should_show(entry.level, entry.category, _shown)


func report(text: String) -> void:
	printed.emit(text)


func run_lines(lines: PackedStringArray) -> void:
	for line: String in lines:
		execute(line)


func execute(line: String) -> void:
	var command: String = ConsoleCommandParser.command_name(line)
	if command.is_empty():
		return
	var id: int = DevCommandId.parse(command)
	if BUILT_IN.has(id):
		_run_built_in(id, line)
		return
	if id == DevCommandId.NONE or not command_help.has(command) or not has_method(HANDLER_PREFIX + command):
		printed.emit("unknown command '%s' (type help)" % command)
		return
	if not NO_LEVEL_COMMANDS.has(id) and not is_instance_valid(_level):
		printed.emit(NO_LEVEL % command)
		return
	var lines: PackedStringArray = call(HANDLER_PREFIX + command, ConsoleCommandParser.arguments(line))
	for text: String in lines:
		printed.emit(text)
#endregion


#region Helpers
## `clear` (the console handles it), `bug` and `bugs`.
func _run_built_in(id: DevCommandId.Id, line: String) -> void:
	if id == DevCommandId.Id.CLEAR:
		return
	if id == DevCommandId.Id.BUGS:
		issues_listed.emit()
		return
	var note: String = raw_tail(line)
	if note.is_empty():
		printed.emit(ISSUE_USAGE)
		return
	issue_requested.emit(note)


func _player() -> Player:
	return get_tree().get_first_node_in_group(Groups.PLAYER) as Player


func _boss_node() -> Boss:
	return _level.find_child(BOSS_NODE, true, false) as Boss


## [arguments, description] of a known command; either may be "".
func _help_parts(command: String) -> PackedStringArray:
	var parts: PackedStringArray = command_help[command].split(HELP_SEPARATOR, true, 1)
	var description: String = parts[1].strip_edges() if parts.size() > 1 else ""
	return PackedStringArray([parts[0].strip_edges(), description])


func _signature_width() -> int:
	var width: int = 0
	for command: String in command_help:
		width = maxi(width, command.length() + 1 + _help_parts(command)[0].length())
	return width


# --- Handlers: `_cmd_<name>`, one per entry of `command_help`. ---


func _cmd_help(arguments: PackedStringArray) -> PackedStringArray:
	var commands: PackedStringArray = command_names()
	if not arguments.is_empty():
		var command: String = arguments[0].to_lower()
		if not command_help.has(command):
			return PackedStringArray(["help: no command '%s'" % arguments[0]])
		commands = PackedStringArray([command])
	printed_rich.emit(help_table(commands))
	return PackedStringArray()


func _cmd_exec(arguments: PackedStringArray) -> PackedStringArray:
	if arguments.size() != 1:
		return PackedStringArray(["exec: usage: exec <cfg>"])
	var lines: PackedStringArray = read_cfg(arguments[0])
	if lines.is_empty():
		return PackedStringArray(["exec: no script '%s' in %s" % [arguments[0], ", ".join(CFG_DIRS)]])
	if _exec_depth >= MAX_EXEC_DEPTH:
		return PackedStringArray(["exec: scripts nest deeper than %d; stopped" % MAX_EXEC_DEPTH])
	GameLogger.info(LogCategory.DEV, "exec %s (%d lines)" % [arguments[0], lines.size()])
	printed.emit("exec: %s (%d lines)" % [arguments[0], lines.size()])
	_exec_depth += 1
	run_lines(lines)
	_exec_depth -= 1
	return PackedStringArray()


func _cmd_log(arguments: PackedStringArray) -> PackedStringArray:
	if arguments.is_empty():
		return DevWorldCommands.log_levels(_shown)
	if arguments[0].to_lower() == LOG_TAIL:
		return DevWorldCommands.log_tail(arguments)
	if arguments.size() != 2:
		return PackedStringArray(["log: usage: log <category|all> <debug|info|warn|error|off>"])
	return DevWorldCommands.log_set(arguments, _shown)


func _cmd_boss(arguments: PackedStringArray) -> PackedStringArray:
	var boss: Boss = _boss_node()
	if boss == null:
		return PackedStringArray(["boss: the level has no boss"])
	return DevBossCommands.run(boss, arguments)


func _cmd_freeze(_arguments: PackedStringArray) -> PackedStringArray:
	_frozen = not _frozen
	var frozen: Array[Node] = get_tree().get_nodes_in_group(Groups.ENEMY)
	var boss: Boss = _boss_node()
	if boss != null:
		frozen.append(boss)
	DevWorldCommands.set_frozen(frozen, _frozen)
	return PackedStringArray(["freeze: %s" % ("on" if _frozen else "off")])


func _cmd_rest(_arguments: PackedStringArray) -> PackedStringArray:
	return DevWorldCommands.rest(_level.area_state)


func _cmd_timescale(arguments: PackedStringArray) -> PackedStringArray:
	return DevWorldCommands.timescale(arguments)


func _cmd_getpos(_arguments: PackedStringArray) -> PackedStringArray:
	return DevPlayerCommands.getpos(_player())


func _cmd_setpos(arguments: PackedStringArray) -> PackedStringArray:
	return DevPlayerCommands.setpos(_player(), arguments)


func _cmd_goto(arguments: PackedStringArray) -> PackedStringArray:
	return DevWorldCommands.goto(_player(), _level, arguments)


func _cmd_find(arguments: PackedStringArray) -> PackedStringArray:
	return DevWorldCommands.find(_level, arguments)


func _cmd_kill(arguments: PackedStringArray) -> PackedStringArray:
	return DevWorldCommands.kill(_level, arguments)


func _cmd_spawn(arguments: PackedStringArray) -> PackedStringArray:
	return DevWorldCommands.spawn(_player(), _level, arguments)


func _cmd_god(_arguments: PackedStringArray) -> PackedStringArray:
	return DevPlayerCommands.god(_player())


func _cmd_heal(_arguments: PackedStringArray) -> PackedStringArray:
	return DevPlayerCommands.heal(_player())


func _cmd_sethp(arguments: PackedStringArray) -> PackedStringArray:
	return DevPlayerCommands.sethp(_player(), arguments)


func _cmd_setstamina(arguments: PackedStringArray) -> PackedStringArray:
	return DevPlayerCommands.setstamina(_player(), arguments)
#endregion
