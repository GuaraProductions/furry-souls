extends GutBaseTest
## BBCode helpers of the developer console.


func test_escape_turns_open_brackets_into_lb_tags() -> void:
	assert_eq(ConsoleMarkup.escape("a [b] c"), "a [lb]b] c")


func test_line_highlights_the_command_prefix() -> void:
	var markup: String = ConsoleMarkup.line("freeze: on")
	assert_eq(markup, ConsoleMarkup.color("freeze:", ConsoleMarkup.COLOR_ACCENT) + " on")


func test_line_without_a_one_word_prefix_is_only_escaped() -> void:
	assert_eq(ConsoleMarkup.line("unknown command 'x': type help"), "unknown command 'x': type help")
	assert_eq(ConsoleMarkup.line("[x]"), "[lb]x]")


func test_log_entry_is_colored_by_level() -> void:
	var warn: LogEntry = LogEntry.create(LogEntry.Level.WARN, LogCategory.DEV, "slow")
	var info: LogEntry = LogEntry.create(LogEntry.Level.INFO, LogCategory.DEV, "ok")
	assert_string_contains(ConsoleMarkup.log_entry(warn), ConsoleMarkup.COLOR_WARN)
	assert_false(ConsoleMarkup.log_entry(info).contains("[color"))
	assert_string_contains(ConsoleMarkup.log_entry(info), "[lb]")


func test_table_has_one_cell_per_header_title_and_row_value() -> void:
	var rows: Array[PackedStringArray] = [PackedStringArray(["a", "b"]), PackedStringArray(["c", "d"])]
	var markup: String = ConsoleMarkup.table(PackedStringArray(["x", "y"]), rows)
	assert_true(markup.begins_with("[table=2]"))
	assert_true(markup.ends_with("[/table]"))
	assert_eq(markup.count("[cell"), 6)
	assert_string_contains(markup, "[b]x[/b]")
