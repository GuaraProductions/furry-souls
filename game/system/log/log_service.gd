class_name LogService
extends Node
## Game logger (autoload `GameLogger`). Keeps a ring buffer, writes a file and prints.
##
## It does not call push_warning or push_error: the engine tap would log the line twice.

#region Constants & Signals
signal entry_logged(entry: LogEntry)

const BUFFER_SIZE: int = 200
const LOG_DIR: String = "user://logs"
const LOG_FILE: String = "game.log"
const KEEP_FILES: int = 5
#endregion

#region State
var write_file: bool = true

var _buffer: Array[LogEntry] = []
var _levels: Dictionary[StringName, int] = {}
var _file: FileAccess = null
var _file_tried: bool = false
var _tap: EngineLogTap = null
#endregion


#region Lifecycle
func _ready() -> void:
	set_process(false)
	set_physics_process(false)
	_tap = EngineLogTap.new()
	_tap.on_pending = _drain_engine_log
	OS.add_logger(_tap)


func _exit_tree() -> void:
	if _tap != null:
		OS.remove_logger(_tap)
		_tap = null
	_file = null
#endregion


#region Public API
func debug(category: StringName, text: String) -> void:
	log_line(LogEntry.Level.DEBUG, category, text)


func info(category: StringName, text: String) -> void:
	log_line(LogEntry.Level.INFO, category, text)


func warn(category: StringName, text: String) -> void:
	log_line(LogEntry.Level.WARN, category, text)


func error(category: StringName, text: String) -> void:
	log_line(LogEntry.Level.ERROR, category, text)


func log_line(level: LogEntry.Level, category: StringName, text: String) -> void:
	if level < level_of(category):
		return
	var entry: LogEntry = LogEntry.create(level, category, text)
	_buffer.append(entry)
	if _buffer.size() > BUFFER_SIZE:
		_buffer.remove_at(0)
	var line: String = entry.format()
	_write_line(line, level >= LogEntry.Level.WARN)
	print(line)
	entry_logged.emit(entry)


func is_enabled(category: StringName, level: LogEntry.Level) -> bool:
	return level >= level_of(category)


func set_level(category: StringName, level: LogEntry.Level) -> void:
	_levels[category] = level


func level_of(category: StringName) -> int:
	return _levels.get(category, LogEntry.Level.INFO)


func reset_levels() -> void:
	_levels.clear()


func tail(count: int) -> Array[LogEntry]:
	var start: int = maxi(0, _buffer.size() - maxi(0, count))
	return _buffer.slice(start)


func tail_lines(count: int) -> PackedStringArray:
	var lines: PackedStringArray = PackedStringArray()
	for entry: LogEntry in tail(count):
		lines.append(entry.format())
	return lines


func clear() -> void:
	_buffer.clear()


func log_file_path() -> String:
	return "%s/%s" % [LOG_DIR, LOG_FILE]
#endregion


#region Helpers
func _drain_engine_log() -> void:
	if _tap == null:
		return
	for item: Dictionary in _tap.take_pending():
		var level: LogEntry.Level = (
			LogEntry.Level.WARN if item[EngineLogTap.KEY_WARNING] else LogEntry.Level.ERROR
		)
		log_line(level, LogCategory.ENGINE, item[EngineLogTap.KEY_TEXT])


func _write_line(line: String, flush: bool) -> void:
	if not write_file:
		return
	if not _file_tried:
		_file_tried = true
		_open_file()
	if _file == null:
		return
	_file.store_line(line)
	if flush:
		_file.flush()


func _open_file() -> void:
	DirAccess.make_dir_recursive_absolute(LOG_DIR)
	_rotate_files()
	_file = FileAccess.open(log_file_path(), FileAccess.WRITE)


func _rotate_files() -> void:
	var stem: String = LOG_FILE.get_basename()
	var ext: String = LOG_FILE.get_extension()
	for index: int in range(KEEP_FILES - 1, 0, -1):
		var older: String = "%s/%s" % [LOG_DIR, _rotated_name(stem, ext, index)]
		var newer: String = (
			log_file_path()
			if index == 1
			else "%s/%s" % [LOG_DIR, _rotated_name(stem, ext, index - 1)]
		)
		if FileAccess.file_exists(newer):
			DirAccess.remove_absolute(older)
			DirAccess.rename_absolute(newer, older)


func _rotated_name(stem: String, ext: String, index: int) -> String:
	return "%s.%d.%s" % [stem, index, ext]
#endregion
