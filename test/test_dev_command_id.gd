extends GutBaseTest
## Command ids and their typed names.


func test_name_of_is_the_lower_case_key() -> void:
	assert_eq(DevCommandId.name_of(DevCommandId.Id.SETSTAMINA), "setstamina")


func test_parse_ignores_case_and_rejects_unknown_names() -> void:
	assert_eq(DevCommandId.parse("GoTo"), DevCommandId.Id.GOTO)
	assert_eq(DevCommandId.parse("dance"), DevCommandId.NONE)
	assert_eq(DevCommandId.parse(""), DevCommandId.NONE)


func test_all_names_round_trip() -> void:
	for command: String in DevCommandId.all_names():
		assert_eq(DevCommandId.name_of(DevCommandId.parse(command)), command)
