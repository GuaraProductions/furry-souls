# gdlint:ignore-file:file-length
class_name DevConsole
extends CanvasLayer
## GoldSrc-style developer console: the backquote key (physical key left of
## `1`) opens it over the game, pauses the tree like the single-player console
## and emits each typed line. It runs nothing itself; the owner executes the
## line and prints the answer back with `print_line`. While typing, the words
## the last token can become are listed under the input line.

#region Constants & Signals
signal command_submitted(line: String)
signal open_changed(open: bool)

const CLOSE_KEY: Key = KEY_ESCAPE
const COMPLETE_KEY: Key = KEY_TAB
const HISTORY_BACK_KEY: Key = KEY_UP
const HISTORY_FORWARD_KEY: Key = KEY_DOWN
const HISTORY_LIMIT: int = 64
## Lines returned by recent_lines().
const RECENT_LIMIT: int = 20
const PROMPT: String = "] "
## Suggestion rows shown at once; the rest is counted.
const MAX_SUGGESTIONS: int = 10
const NO_SELECTION: int = -1
const HEADLESS_DISPLAY: String = "headless"
#endregion

#region Exports
@export_group("Console")
## Provides the console key ("dev_console").
@export var controls: PlayerControls
## A shipped export has no console unless this is set.
@export var enabled_in_release: bool = false
#endregion

#region State
@onready var _panel: Control = %Panel
@onready var _log: RichTextLabel = %Log
@onready var _line: LineEdit = %Input
@onready var _suggest_box: Control = %SuggestBox
@onready var _suggest_text: RichTextLabel = %Suggestions

var _enabled: bool = true
var _open: bool = false
var _was_paused: bool = false
var _saved_mouse_mode: Input.MouseMode = Input.MOUSE_MODE_VISIBLE
var _history: PackedStringArray = PackedStringArray()
## Position while browsing the history; -1 is the line being typed.
var _history_index: int = -1
var _commands: PackedStringArray = PackedStringArray()
## Returns `Dictionary[String, PackedStringArray]`: words per command. Asked
## once per opening, because the words follow the loaded map.
var _word_source: Callable = Callable()
var _usage_source: Callable = Callable()
var _words: Dictionary[String, PackedStringArray] = {}
## The words listed under the input line, and the one Tab put into the line.
var _suggestions: PackedStringArray = PackedStringArray()
var _selected: int = NO_SELECTION
var _frame_on_open: Image = null
#endregion


#region Lifecycle
func _ready() -> void:
	set_process(false)
	if controls == null:
		push_warning("DevConsole: controls is not set; the console key is disabled.")
	else:
		for action: StringName in controls.missing_actions():
			push_warning("DevConsole: action '%s' is not in the InputMap." % action)
	_enabled = enabled_in_release or OS.is_debug_build()
	_panel.visible = false
	_suggest_box.visible = false
	_line.text_submitted.connect(_on_input_text_submitted)
	_line.text_changed.connect(_on_input_text_changed)


func _input(event: InputEvent) -> void:
	if not _enabled:
		return
	if controls != null and event.is_action_pressed(controls.dev_console):
		if _open:
			close()
		else:
			open()
		get_viewport().set_input_as_handled()
		return
	if not _open:
		return
	var key := event as InputEventKey
	if key == null or not key.pressed:
		return
	if _handle_key(key):
		get_viewport().set_input_as_handled()
#endregion


#region Public API
func set_enabled(enabled: bool) -> void:
	## A disabled console ignores its key (another host owns the console).
	if not enabled:
		close()
	_enabled = enabled


func set_completions(
		commands: PackedStringArray,
		word_source: Callable,
		usage_source: Callable = Callable(),
) -> void:
	## usage_source(command: String) -> String gives the help line of a command.
	_commands = commands
	_word_source = word_source
	_usage_source = usage_source


func is_open() -> bool:
	return _open


func suggestions() -> PackedStringArray:
	return _suggestions


func recent_lines() -> PackedStringArray:
	## The last submitted lines, oldest first (a copy). The title screen's `bug`
	## report uses it, because only a running game has `DevCommands`.
	return _history.slice(maxi(0, _history.size() - RECENT_LIMIT))


func line_text() -> String:
	return _line.text


func frame_on_open() -> Image:
	## The frame the player saw before the console covered it; null headless.
	return _frame_on_open


func open() -> void:
	if _open or not _enabled:
		return
	_open = true
	_was_paused = get_tree().paused
	_saved_mouse_mode = Input.mouse_mode
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_words = {}
	if _word_source.is_valid():
		_words = _word_source.call()
	_frame_on_open = _capture_frame()
	_panel.visible = true
	set_line("")
	_line.grab_focus.call_deferred()
	open_changed.emit(true)


func close() -> void:
	if not _open:
		return
	_open = false
	_panel.visible = false
	_suggest_box.visible = false
	_line.release_focus()
	get_tree().paused = _was_paused
	Input.mouse_mode = _saved_mouse_mode
	open_changed.emit(false)


func print_line(text: String) -> void:
	## Plain text: escaped, with the "<command>: " prefix highlighted.
	print_markup(ConsoleMarkup.line(text))


func print_markup(bbcode: String) -> void:
	## BBCode from `ConsoleMarkup` (tables, colors). Escape plain parts first.
	_log.append_text(bbcode)
	_log.newline()


func log_text() -> String:
	## The log without BBCode tags.
	return _log.get_parsed_text()


func set_line(text: String) -> void:
	## Replaces the typed line as if the user had typed it.
	_line.text = text
	_line.caret_column = text.length()
	_on_input_text_changed(text)


func complete_or_cycle(backwards: bool = false) -> void:
	## Tab: complete a single match or the common start of many; once that adds
	## nothing, each further Tab puts the next suggestion into the line.
	if _selected == NO_SELECTION:
		var result := ConsoleCompleter.complete(_line.text, _commands, _words)
		if result.line != _line.text or result.matches.size() <= 1:
			set_line(result.line)
			return
	if _suggestions.is_empty():
		return
	var step := -1 if backwards else 1
	if _selected == NO_SELECTION:
		_selected = _suggestions.size() - 1 if backwards else 0
	else:
		_selected = posmod(_selected + step, _suggestions.size())
	## Setting `text` from code does not emit `text_changed`, so the list stays.
	_line.text = ConsoleCompleter.replace_last_token(_line.text, _suggestions[_selected])
	_line.caret_column = _line.text.length()
	_draw_suggestions()


func submit(text: String) -> void:
	## Runs a typed line: echo, history, then `clear` or `command_submitted`.
	set_line("")
	_history_index = -1
	var line := text.strip_edges()
	if line.is_empty():
		return
	print_markup(ConsoleMarkup.echo(PROMPT + line))
	if _history.is_empty() or _history[-1] != line:
		_history.append(line)
		if _history.size() > HISTORY_LIMIT:
			_history.remove_at(0)
	if DevCommandId.parse(ConsoleCommandParser.command_name(line)) == DevCommandId.Id.CLEAR:
		_log.clear()
		return
	command_submitted.emit(line)
#endregion


#region Helpers
func _capture_frame() -> Image:
	if DisplayServer.get_name() == HEADLESS_DISPLAY:
		return null
	var texture := get_viewport().get_texture()
	return null if texture == null else texture.get_image()


func _handle_key(key: InputEventKey) -> bool:
	match key.keycode:
		CLOSE_KEY:
			close()
		COMPLETE_KEY:
			complete_or_cycle(key.shift_pressed)
		HISTORY_BACK_KEY:
			_browse_history(1)
		HISTORY_FORWARD_KEY:
			_browse_history(-1)
		_:
			return false
	return true


func _browse_history(step: int) -> void:
	if _history.is_empty():
		return
	_history_index = clampi(_history_index + step, -1, _history.size() - 1)
	set_line("" if _history_index < 0 else _history[_history.size() - 1 - _history_index])


func _draw_suggestions() -> void:
	var rows := PackedStringArray()
	var exact := _suggestions.size() == 1 \
			and ConsoleCommandParser.tokens(_line.text).has(_suggestions[0])
	if not exact:
		for index: int in mini(_suggestions.size(), MAX_SUGGESTIONS):
			rows.append(_row(index))
		if _suggestions.size() > MAX_SUGGESTIONS:
			var more: String = "... %d more (keep typing)" % (_suggestions.size() - MAX_SUGGESTIONS)
			rows.append(ConsoleMarkup.color(more, ConsoleMarkup.COLOR_DIM))
	var usage := _usage_of(ConsoleCommandParser.command_name(_line.text))
	if rows.is_empty() and not usage.is_empty():
		rows.append(ConsoleMarkup.color(ConsoleMarkup.escape(usage), ConsoleMarkup.COLOR_DIM))
	_suggest_text.text = "\n".join(rows)
	_suggest_box.visible = _open and not rows.is_empty()


func _usage_of(command: String) -> String:
	if command.is_empty() or not _usage_source.is_valid():
		return ""
	return _usage_source.call(command)


func _row(index: int) -> String:
	## Entity names may carry `[`; escape them so BBCode does not read a tag.
	var word := ConsoleMarkup.escape(_suggestions[index])
	if index == _selected:
		return ConsoleMarkup.color("> " + word, ConsoleMarkup.COLOR_SELECTED)
	return "  " + word
#endregion


#region Signal Handlers
func _on_input_text_changed(text: String) -> void:
	## A typed key starts a new list (Tab cycling ends).
	_selected = NO_SELECTION
	_suggestions = PackedStringArray()
	if not text.strip_edges().is_empty():
		_suggestions = ConsoleCompleter.candidates(text, _commands, _words)
	_draw_suggestions()


func _on_input_text_submitted(text: String) -> void:
	submit(text)
#endregion
