extends GutBaseTest
## The parsing of the player console commands.


func test_parse_coordinates_reads_three_or_four_numbers() -> void:
	assert_eq(DevPlayerCommands.parse_coordinates(PackedStringArray(["1", "-2.5", "3"])).size(), 3)
	var with_yaw: PackedFloat64Array = DevPlayerCommands.parse_coordinates(
		PackedStringArray(["1", "2", "3", "90"]))
	assert_eq(with_yaw[3], 90.0)


func test_parse_coordinates_rejects_bad_input() -> void:
	assert_true(DevPlayerCommands.parse_coordinates(PackedStringArray(["1", "2"])).is_empty())
	assert_true(DevPlayerCommands.parse_coordinates(PackedStringArray(["1", "2", "x"])).is_empty())
	assert_true(DevPlayerCommands.parse_coordinates(PackedStringArray(["1", "2", "3", "4", "5"])).is_empty())


func test_parse_amount_accepts_only_a_number_in_range() -> void:
	assert_eq(DevPlayerCommands.parse_amount(PackedStringArray(["50"]), 1.0, 100.0), 50.0)
	assert_true(is_nan(DevPlayerCommands.parse_amount(PackedStringArray(["0"]), 1.0, 100.0)))
	assert_true(is_nan(DevPlayerCommands.parse_amount(PackedStringArray(["101"]), 1.0, 100.0)))
	assert_true(is_nan(DevPlayerCommands.parse_amount(PackedStringArray(["abc"]), 1.0, 100.0)))
	assert_true(is_nan(DevPlayerCommands.parse_amount(PackedStringArray(), 1.0, 100.0)))
