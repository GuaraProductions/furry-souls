extends GutBaseTest

const CONTROLS_UID: String = "uid://c2e1upsf2bvyo"


func test_tres_loads() -> void:
	var controls: PlayerControls = load(CONTROLS_UID) as PlayerControls
	assert_not_null(controls)


func test_every_action_is_in_input_map() -> void:
	var controls: PlayerControls = load(CONTROLS_UID) as PlayerControls
	assert_eq(controls.missing_actions(), [] as Array[StringName])


func test_actions_are_unique() -> void:
	var controls: PlayerControls = load(CONTROLS_UID) as PlayerControls
	var seen: Dictionary[StringName, bool] = {}
	for action: StringName in controls.all_actions():
		assert_false(seen.has(action), "duplicate action %s" % action)
		seen[action] = true


func test_missing_action_is_reported() -> void:
	var controls: PlayerControls = PlayerControls.new()
	controls.block = &"does_not_exist"
	assert_has(controls.missing_actions(), &"does_not_exist")
