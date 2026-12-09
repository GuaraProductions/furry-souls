extends GutBaseTest

const CONTROLS_UID: String = "uid://c2e1upsf2bvyo"


func test_every_action_is_in_input_map() -> void:
	var controls: PlayerControls = load(CONTROLS_UID) as PlayerControls
	assert_eq(controls.missing_actions(), [] as Array[StringName])


func test_missing_action_is_reported() -> void:
	var controls: PlayerControls = PlayerControls.new()
	controls.block = &"does_not_exist"
	assert_has(controls.missing_actions(), &"does_not_exist")
