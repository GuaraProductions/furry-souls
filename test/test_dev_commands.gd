extends GutBaseTest
## The dispatch of DevCommands and the committed cfg scripts. The commands come
## from dev_tools.tscn, which holds the one `command_help` list.

const DEV_TOOLS_SCENE: String = "uid://bdevt00ls1scn"
const COMMANDS_NODE: NodePath = ^"Commands"
const RECORDER_NODE: NodePath = ^"IssueRecorder"
## The `bug` test reaches the real IssueRecorder: keep its reports out of res://reports.
const ISSUES_DIR: String = "user://test_dev_commands_issues"

var _commands: DevCommands
var _printed: PackedStringArray = PackedStringArray()
var _rich: PackedStringArray = PackedStringArray()
var _notes: PackedStringArray = PackedStringArray()
var _listed: int = 0


func before_each() -> void:
	var tools: DevTools = (load(DEV_TOOLS_SCENE) as PackedScene).instantiate() as DevTools
	(tools.get_node(RECORDER_NODE) as IssueRecorder).output_dir = ISSUES_DIR
	add_child_autofree(tools)
	_commands = tools.get_node(COMMANDS_NODE) as DevCommands
	_printed = PackedStringArray()
	_rich = PackedStringArray()
	_notes = PackedStringArray()
	_listed = 0
	_commands.printed.connect(func(text: String) -> void: _printed.append(text))
	_commands.printed_rich.connect(func(bbcode: String) -> void: _rich.append(bbcode))
	_commands.issue_requested.connect(func(note: String) -> void: _notes.append(note))
	_commands.issues_listed.connect(func() -> void: _listed += 1)


func after_each() -> void:
	GameLogger.reset_levels()
	_clean_issues()


func _clean_issues() -> void:
	if not DirAccess.dir_exists_absolute(ISSUES_DIR):
		return
	for folder: String in DirAccess.get_directories_at(ISSUES_DIR):
		var path: String = ISSUES_DIR.path_join(folder)
		for file: String in DirAccess.get_files_at(path):
			DirAccess.remove_absolute(path.path_join(file))
		DirAccess.remove_absolute(path)


func test_unknown_command_is_reported() -> void:
	_commands.execute("dance now")
	assert_string_contains(_printed[0], "unknown command 'dance'")


func test_level_commands_refuse_without_a_level() -> void:
	_commands.execute("god")
	assert_string_contains(_printed[0], "no level")


func test_help_explains_one_command() -> void:
	_commands.execute("help goto")
	assert_eq(_rich, PackedStringArray([_commands.help_table(PackedStringArray(["goto"]))]))
	assert_string_contains(_rich[0], "goto")
	assert_string_contains(_rich[0], "teleport")
	assert_false(_rich[0].contains("heal"))
	_commands.execute("help nothing")
	assert_string_contains(_printed[0], "no command")


func test_bug_sends_the_raw_note() -> void:
	_commands.execute("bug  the boss  \"clips\" the wall ")
	assert_eq(_notes[0], "the boss  \"clips\" the wall")


func test_bug_without_a_note_prints_the_usage() -> void:
	_commands.execute("bug")
	assert_eq(_printed[0], DevCommands.ISSUE_USAGE)
	assert_true(_notes.is_empty())


func test_bugs_asks_the_owner_to_list() -> void:
	_commands.execute("bugs")
	assert_eq(_listed, 1)


func test_raw_tail_keeps_the_text_after_the_command() -> void:
	assert_eq(DevCommands.raw_tail("bug a b"), "a b")
	assert_eq(DevCommands.raw_tail("bug"), "")


func test_exec_reports_a_missing_script() -> void:
	_commands.execute("exec no_such_script")
	assert_string_contains(_printed[0], "no script")


func test_every_command_id_has_a_handler_and_help() -> void:
	assert_eq(_commands.missing_handlers(), PackedStringArray())
	assert_eq(_commands.undocumented_handlers(), PackedStringArray())
	assert_eq(_commands.help_mismatches(), PackedStringArray())


func test_a_help_entry_without_a_command_id_is_found() -> void:
	# A copy: the scene may share its dictionary between instances.
	_commands.command_help = _commands.command_help.duplicate()
	_commands.command_help["dance"] = " - not real"
	assert_eq(_commands.help_mismatches(), PackedStringArray(["dance"]))
	_commands.execute("dance")
	assert_string_contains(_printed[0], "unknown command 'dance'")


func test_usage_aligns_the_descriptions() -> void:
	var god: String = _commands.usage_of("god")
	var goto: String = _commands.usage_of("goto")
	assert_true(god.begins_with("god "))
	assert_true(goto.begins_with("goto <target> "))
	assert_eq(god.find(DevCommands.HELP_SEPARATOR), goto.find(DevCommands.HELP_SEPARATOR))
	assert_eq(_commands.usage_of("nothing"), "")


func test_help_prints_one_table_with_every_command() -> void:
	_commands.execute("help")
	assert_eq(_printed.size(), 0)
	assert_eq(_rich.size(), 1)
	assert_string_contains(_rich[0], "[table=%d]" % DevCommands.HELP_HEADER.size())
	for command: String in _commands.command_names():
		assert_string_contains(_rich[0], "]%s[" % command)


func test_help_table_escapes_brackets_in_the_help_text() -> void:
	## "[cmd]" in the help of `help` must show as text, not as a tag.
	var table: String = _commands.help_table(PackedStringArray(["help"]))
	assert_string_contains(table, "[lb]cmd]")


func test_committed_cfg_scripts_use_only_known_commands() -> void:
	var names: PackedStringArray = DevCommands.cfg_names()
	assert_true(names.has("boss_p2"))
	assert_true(names.has("example"))
	for cfg: String in names:
		for line: String in DevCommands.read_cfg(cfg):
			assert_true(_commands.command_help.has(ConsoleCommandParser.command_name(line)), line)


func test_boss_p2_script_reaches_phase_two() -> void:
	var lines: PackedStringArray = DevCommands.read_cfg("boss_p2")
	assert_eq(lines, PackedStringArray(["god", "boss start", "goto boss", "boss phase 2"]))


func test_shows_entry_follows_the_log_command() -> void:
	var info: LogEntry = LogEntry.create(LogEntry.Level.INFO, LogCategory.AI, "x")
	assert_false(_commands.shows_entry(info))
	_commands.execute("log ai info")
	assert_true(_commands.shows_entry(info))
	_commands.execute("log ai off")
	assert_false(_commands.shows_entry(info))
