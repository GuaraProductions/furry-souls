extends GutBaseTest


func test_level_name() -> void:
	assert_eq(LogEntry.level_name(LogEntry.Level.DEBUG), "DEBUG")
	assert_eq(LogEntry.level_name(LogEntry.Level.ERROR), "ERROR")


func test_parse_level_ignores_case() -> void:
	assert_eq(LogEntry.parse_level("warn"), LogEntry.Level.WARN)
	assert_eq(LogEntry.parse_level("Info"), LogEntry.Level.INFO)
	assert_eq(LogEntry.parse_level("nope"), -1)


func test_format() -> void:
	var entry: LogEntry = LogEntry.create(LogEntry.Level.WARN, LogCategory.BOSS, "hi")
	entry.time_msec = 1500
	assert_eq(entry.format(), "[   1.500] WARN  boss: hi")
