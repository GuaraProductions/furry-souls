extends GutBaseTest
## Tab completion of console command names and their first argument.

const COMMANDS: PackedStringArray = ["getpos", "give", "map", "noclip", "setpos"]


func _arguments() -> Dictionary[String, PackedStringArray]:
	var words: Dictionary[String, PackedStringArray] = {
		"map": PackedStringArray(["c_start", "c_start2", "c_sewer"]),
		"give": PackedStringArray(["weapon_glock", "weapon_shotgun"]),
	}
	return words


func test_a_unique_command_prefix_completes_with_a_space() -> void:
	var result := ConsoleCompleter.complete("noc", COMMANDS, _arguments())

	assert_eq(result.line, "noclip ")
	assert_eq(result.matches, PackedStringArray(["noclip"]))


func test_an_ambiguous_prefix_extends_to_the_common_part() -> void:
	var result := ConsoleCompleter.complete("g", COMMANDS, _arguments())

	assert_eq(result.line, "g")
	assert_eq(result.matches, PackedStringArray(["getpos", "give"]))


func test_completes_the_argument_of_a_known_command() -> void:
	var result := ConsoleCompleter.complete("map c_se", COMMANDS, _arguments())

	assert_eq(result.line, "map c_sewer ")


func test_extends_an_argument_to_the_common_prefix() -> void:
	var result := ConsoleCompleter.complete("map c_st", COMMANDS, _arguments())

	assert_eq(result.line, "map c_start")
	assert_eq(result.matches, PackedStringArray(["c_start", "c_start2"]))


func test_a_command_without_argument_words_is_unchanged() -> void:
	var result := ConsoleCompleter.complete("setpos 1", COMMANDS, _arguments())

	assert_eq(result.line, "setpos 1")
	assert_eq(result.matches.size(), 0)


func test_matching_ignores_case() -> void:
	var result := ConsoleCompleter.complete("give WEAPON_SH", COMMANDS, _arguments())

	assert_eq(result.line, "give weapon_shotgun ")


func test_candidates_follow_the_typed_prefix() -> void:
	assert_eq(ConsoleCompleter.candidates("g", COMMANDS, _arguments()),
		PackedStringArray(["getpos", "give"]))
	assert_eq(ConsoleCompleter.candidates("map c_st", COMMANDS, _arguments()),
		PackedStringArray(["c_start", "c_start2"]))


func test_candidates_list_every_argument_after_the_command_and_a_space() -> void:
	var found := ConsoleCompleter.candidates("give ", COMMANDS, _arguments())

	assert_eq(found, PackedStringArray(["weapon_glock", "weapon_shotgun"]))


func test_candidates_stop_after_the_first_argument() -> void:
	assert_eq(ConsoleCompleter.candidates("give weapon_glock ", COMMANDS, _arguments()).size(), 0)


func test_replace_last_token_swaps_the_command_or_the_argument() -> void:
	assert_eq(ConsoleCompleter.replace_last_token("gi", "give"), "give")
	assert_eq(ConsoleCompleter.replace_last_token("map c_s", "c_sewer"), "map c_sewer")
	assert_eq(ConsoleCompleter.replace_last_token("map ", "c_start"), "map c_start")
