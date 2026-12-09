extends GutBaseTest
## Splitting a console line into a command name and its arguments.


func test_splits_the_name_and_the_arguments() -> void:
	var tokens := ConsoleCommandParser.tokens("give weapon_shotgun 2")

	assert_eq(tokens, PackedStringArray(["give", "weapon_shotgun", "2"]))


func test_collapses_repeated_spaces_and_tabs() -> void:
	var tokens := ConsoleCommandParser.tokens("  setpos\t10   -20  30 ")

	assert_eq(tokens, PackedStringArray(["setpos", "10", "-20", "30"]))


func test_keeps_a_quoted_argument_in_one_token() -> void:
	var tokens := ConsoleCommandParser.tokens("say \"two words\" end")

	assert_eq(tokens, PackedStringArray(["say", "two words", "end"]))


func test_an_empty_line_has_no_tokens() -> void:
	assert_eq(ConsoleCommandParser.tokens("   ").size(), 0)


func test_the_command_name_is_lower_case() -> void:
	assert_eq(ConsoleCommandParser.command_name("NoClip"), "noclip")
	assert_eq(ConsoleCommandParser.command_name(""), "")


func test_arguments_drop_the_command_name() -> void:
	var arguments := ConsoleCommandParser.arguments("map c_start2")

	assert_eq(arguments, PackedStringArray(["c_start2"]))
