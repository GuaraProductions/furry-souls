extends GutBaseTest

var _log: LogService


func before_each() -> void:
	_log = LogService.new()
	_log.write_file = false


func after_each() -> void:
	_log.free()


func test_default_level_is_info() -> void:
	_log.debug(LogCategory.AI, "x")
	assert_eq(_log.tail(10).size(), 0)
	_log.info(LogCategory.AI, "y")
	assert_eq(_log.tail(10).size(), 1)


func test_level_filter_per_category() -> void:
	_log.set_level(LogCategory.AI, LogEntry.Level.DEBUG)
	_log.debug(LogCategory.AI, "a")
	_log.debug(LogCategory.BOSS, "b")
	assert_eq(_log.tail(10).size(), 1)
	assert_true(_log.is_enabled(LogCategory.AI, LogEntry.Level.DEBUG))
	_log.reset_levels()
	assert_false(_log.is_enabled(LogCategory.AI, LogEntry.Level.DEBUG))


func test_ring_buffer_keeps_last_200() -> void:
	for i: int in LogService.BUFFER_SIZE + 1:
		_log.info(LogCategory.DEV, str(i))
	var all: Array[LogEntry] = _log.tail(1000)
	assert_eq(all.size(), LogService.BUFFER_SIZE)
	assert_eq(all[0].text, "1")
	assert_eq(all[-1].text, "200")


func test_tail_newest_last_and_lines() -> void:
	_log.info(LogCategory.DEV, "one")
	_log.info(LogCategory.DEV, "two")
	var last: Array[LogEntry] = _log.tail(1)
	assert_eq(last[0].text, "two")
	assert_eq(_log.tail_lines(2).size(), 2)
	_log.clear()
	assert_eq(_log.tail(5).size(), 0)


func test_entry_logged_signal() -> void:
	watch_signals(_log)
	_log.warn(LogCategory.UI, "w")
	assert_signal_emitted(_log, "entry_logged")
