extends GutBaseTest

const PLAYER_SCENE: String = "uid://bxgqkkryaqyqx"
const GATE_SCENE: String = "uid://fogg4t3m2k1ab"

var _player: Player
var _gate: FogGate
var _encounter: BossEncounter
var _area: AreaState
var _started: int = 0


func before_each() -> void:
	var stats: CharacterStats = CharacterStats.new()
	_area = AreaState.new()
	_encounter = BossEncounter.new()
	_started = 0
	_encounter.started.connect(func() -> void: _started += 1)
	_player = (load(PLAYER_SCENE) as PackedScene).instantiate() as Player
	_player.stats = stats
	_player.area_state = _area
	for path: String in ["%Stamina", "%Health"]:
		var component: Node = _player.get_node(path)
		component.stats = stats
		component.area_state = _area
	add_child_autofree(_player)
	_gate = (load(GATE_SCENE) as PackedScene).instantiate() as FogGate
	_gate.encounter = _encounter
	_gate.area_state = _area
	add_child_autofree(_gate)
	_gate.global_position = Vector3(0.0, 0.0, -5.0)


func _press_interact() -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = _player.controls.interact
	event.pressed = true
	_player._unhandled_input(event)


func _finish_traverse() -> void:
	for i: int in 80:
		_player.state_machine.physics_update(0.02)


func _fog() -> Node3D:
	return _gate.get_node("%Fog") as Node3D


func test_setup() -> void:
	assert_true(_gate.is_wall_on())
	assert_true(_fog().visible)


func test_interact_without_target_is_ignored() -> void:
	_press_interact()
	assert_eq(_player.state_machine.current_name(), PlayerStates.IDLE)
	assert_eq(_started, 0)


func test_near_player_traverses_then_wall_on_and_encounter_starts() -> void:
	_player.set_interactable(_gate)
	_press_interact()
	assert_eq(_player.state_machine.current_name(), PlayerStates.FOG_TRAVERSE)
	assert_false(_gate.is_wall_on())
	_finish_traverse()
	assert_true(_gate.is_wall_on())
	assert_eq(_started, 1)
	assert_eq(_player.state_machine.current_name(), PlayerStates.IDLE)


func test_active_encounter_blocks_second_traverse() -> void:
	_encounter.start()
	_player.set_interactable(_gate)
	_press_interact()
	assert_eq(_player.state_machine.current_name(), PlayerStates.IDLE)


func test_not_idle_or_jog_does_not_interact() -> void:
	_player.set_interactable(_gate)
	_player.state_machine.transition_to(PlayerStates.ROLL)
	_press_interact()
	assert_eq(_player.state_machine.current_name(), PlayerStates.ROLL)


func test_defeated_hides_fog_wall_and_prompt() -> void:
	_encounter.start()
	_encounter.defeat()
	assert_false(_fog().visible)
	assert_false(_gate.is_wall_on())
	assert_false((_gate.get_node("%Prompt") as Label3D).visible)


func test_reset_brings_fog_and_wall_back() -> void:
	_player.set_interactable(_gate)
	_press_interact()
	_finish_traverse()
	_area.request_reset()
	assert_true(_gate.is_wall_on())
	assert_true(_fog().visible)


func test_reset_after_defeat_keeps_fog_hidden() -> void:
	_encounter.start()
	_encounter.defeat()
	_area.request_reset()
	assert_false(_fog().visible)
	assert_false(_gate.is_wall_on())


func test_fog_loop_stops_when_the_fog_goes_away() -> void:
	var loop: AudioStreamPlayer3D = _gate.get_node("%FogLoop")
	assert_true(loop.playing)
	_encounter.start()
	_encounter.defeat()
	assert_false(loop.playing)
