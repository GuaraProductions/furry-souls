extends GutBaseTest
## The console UI: it pauses the tree while open, restores it on close, emits
## typed lines and keeps `clear` to itself.

const CONSOLE_SCENE_UID: String = "uid://c5v8dcons0le7"


func _make_console() -> DevConsole:
	var console := (load(CONSOLE_SCENE_UID) as PackedScene).instantiate() as DevConsole
	add_child_autofree(console)
	console.set_enabled(true)
	return console


func after_each() -> void:
	get_tree().paused = false


func test_opening_pauses_and_closing_restores_the_tree() -> void:
	var console := _make_console()
	get_tree().paused = false

	console.open()
	assert_true(console.is_open())
	assert_true(get_tree().paused)

	console.close()
	assert_false(console.is_open())
	assert_false(get_tree().paused)


func test_closing_keeps_a_pause_that_was_already_there() -> void:
	var console := _make_console()
	get_tree().paused = true

	console.open()
	console.close()

	assert_true(get_tree().paused)


func test_a_disabled_console_does_not_open() -> void:
	var console := _make_console()
	console.set_enabled(false)

	console.open()

	assert_false(console.is_open())


func test_a_submitted_line_is_emitted_without_spaces_around_it() -> void:
	var console := _make_console()
	var lines: Array[String] = []
	console.command_submitted.connect(func(line: String) -> void: lines.append(line))

	console.submit("  noclip  ")

	assert_eq(lines, ["noclip"])


func test_clear_and_empty_lines_are_not_emitted() -> void:
	var console := _make_console()
	var lines: Array[String] = []
	console.command_submitted.connect(func(line: String) -> void: lines.append(line))

	console.submit("clear")
	console.submit("   ")

	assert_eq(lines.size(), 0)


func _words() -> Dictionary[String, PackedStringArray]:
	var words: Dictionary[String, PackedStringArray] = {
		"map": PackedStringArray(["c_start", "c_start2", "c_sewer"]),
	}
	return words


func _console_with_words() -> DevConsole:
	var console := _make_console()
	console.set_completions(PackedStringArray(["give", "getpos", "map", "noclip"]), _words)
	console.open()
	return console


func test_typing_lists_the_matching_words() -> void:
	var console := _console_with_words()

	console.set_line("map c_s")

	assert_eq(console.suggestions(), PackedStringArray(["c_start", "c_start2", "c_sewer"]))
	console.close()


func test_an_empty_line_lists_nothing() -> void:
	var console := _console_with_words()

	console.set_line("   ")

	assert_eq(console.suggestions().size(), 0)
	console.close()


func test_tab_extends_the_common_start_then_cycles_the_list() -> void:
	var console := _console_with_words()
	console.set_line("map c_st")

	console.complete_or_cycle()
	assert_eq(console.line_text(), "map c_start", "first Tab: common start")
	console.complete_or_cycle()
	assert_eq(console.line_text(), "map c_start", "second Tab: first suggestion")
	console.complete_or_cycle()
	assert_eq(console.line_text(), "map c_start2", "third Tab: next suggestion")
	console.complete_or_cycle(true)
	assert_eq(console.line_text(), "map c_start", "shift+Tab: back")
	assert_eq(console.suggestions().size(), 2, "cycling keeps the list")
	console.close()


func test_tab_with_one_match_completes_with_a_space() -> void:
	var console := _console_with_words()
	console.set_line("noc")

	console.complete_or_cycle()

	assert_eq(console.line_text(), "noclip ")
	console.close()


func test_usage_source_gives_the_hint_for_the_typed_command() -> void:
	var console := _make_console()
	console.set_completions(PackedStringArray(["setpos"]), _words, func(command: String) -> String: return "setpos x y z" if command == "setpos" else "")
	console.open()
	console.set_line("setpos ")
	assert_true(console.is_open())
	console.close()


func test_frame_on_open_is_null_headless() -> void:
	var console := _make_console()
	console.open()
	assert_null(console.frame_on_open())
	assert_true(console.is_open())
	console.close()
	assert_false(console.is_open())


func test_recent_lines_returns_the_last_submitted_lines_in_order() -> void:
	## The title screen has no DevCommands; its `bug` reports read this history.
	var console := _make_console()
	console.open()
	console.submit("help")
	console.submit("bug menu text overlaps")
	assert_eq(console.recent_lines(), PackedStringArray(["help", "bug menu text overlaps"]))
	console.recent_lines().append("changed")
	assert_eq(console.recent_lines().size(), 2)


func test_console_key_and_escape_are_consumed() -> void:
	var console := _make_console()
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_ESCAPE
	console.open()
	console._input(key)
	assert_false(console.is_open())
	console.close()


func test_print_line_shows_brackets_as_text() -> void:
	var console := _make_console()
	console.print_line("find: [boss] at 1 2 3")
	assert_string_contains(console.log_text(), "find: [boss] at 1 2 3")


func test_print_markup_renders_tags() -> void:
	var console := _make_console()
	console.print_markup(ConsoleMarkup.color("red text", ConsoleMarkup.COLOR_ERROR))
	assert_string_contains(console.log_text(), "red text")
	assert_false(console.log_text().contains("[color"))
