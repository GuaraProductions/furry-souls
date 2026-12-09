class_name LogEntry
extends RefCounted
## One log line: time, level, category and text.

enum Level { DEBUG, INFO, WARN, ERROR }

const LEVEL_NAMES: Array[String] = ["DEBUG", "INFO", "WARN", "ERROR"]

var time_msec: int = 0
var level: Level = Level.INFO
var category: StringName = &""
var text: String = ""


static func create(entry_level: Level, entry_category: StringName, entry_text: String) -> LogEntry:
	var entry: LogEntry = LogEntry.new()
	entry.time_msec = Time.get_ticks_msec()
	entry.level = entry_level
	entry.category = entry_category
	entry.text = entry_text
	return entry


static func level_name(value: int) -> String:
	if value < 0 or value >= LEVEL_NAMES.size():
		return "?"
	return LEVEL_NAMES[value]


static func parse_level(level_text: String) -> int:
	return LEVEL_NAMES.find(level_text.strip_edges().to_upper())


func format() -> String:
	return "[%8.3f] %-5s %s: %s" % [time_msec / 1000.0, level_name(level), category, text]
