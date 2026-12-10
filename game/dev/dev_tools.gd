class_name DevTools
extends Node
## The developer tools as one scene: the console UI, the commands and the bug
## recorder. The children emit signals; this node wires them and calls down.
## The owner (Main) only calls `bind` after it loads the level.

@onready var _console: DevConsole = %Console
@onready var _commands: DevCommands = %Commands
@onready var _recorder: IssueRecorder = %IssueRecorder


func _ready() -> void:
	set_process(false)
	_console.set_completions(_commands.command_names(), _commands.argument_words, _commands.usage_of)
	_console.command_submitted.connect(_commands.execute)
	_commands.printed.connect(_console.print_line)
	_commands.printed_rich.connect(_console.print_markup)
	_commands.issue_requested.connect(_on_commands_issue_requested)
	_commands.issues_listed.connect(_on_commands_issues_listed)
	GameLogger.entry_logged.connect(_on_game_logger_entry_logged)


func _exit_tree() -> void:
	# GameLogger is an autoload: it outlives this scene.
	if GameLogger.entry_logged.is_connected(_on_game_logger_entry_logged):
		GameLogger.entry_logged.disconnect(_on_game_logger_entry_logged)


func bind(level: AreaPrincipal) -> void:
	_commands.bind(level)
	_recorder.bind(level)


func _on_commands_issue_requested(note: String) -> void:
	var path: String = _recorder.record(note, _console.frame_on_open(), _console.recent_lines())
	_commands.report("bug: saved %s" % path if not path.is_empty() else "bug: could not save the report")


func _on_commands_issues_listed() -> void:
	for line: String in _recorder.list():
		_commands.report(line)


func _on_game_logger_entry_logged(entry: LogEntry) -> void:
	if _commands.shows_entry(entry):
		_console.print_markup(ConsoleMarkup.log_entry(entry))
