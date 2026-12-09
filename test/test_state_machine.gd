extends GutBaseTest


class RecordingState:
	extends State
	var log: Array[String] = []

	func enter(_msg: Dictionary) -> void:
		log.append("enter")

	func exit() -> void:
		log.append("exit")

	func physics_update(_delta: float) -> void:
		log.append("update")


class ReadyOwner:
	extends Node
	var did_ready: bool = false

	func _ready() -> void:
		did_ready = true


class OwnerCheckState:
	extends State
	var owner_ready_at_enter: bool = false

	func enter(_msg: Dictionary) -> void:
		owner_ready_at_enter = (owner as ReadyOwner).did_ready


var _machine: StateMachine
var _a: RecordingState
var _b: RecordingState


func before_each() -> void:
	_machine = StateMachine.new()
	_a = RecordingState.new()
	_a.name = "A"
	_b = RecordingState.new()
	_b.name = "B"
	_machine.add_child(_a)
	_machine.add_child(_b)
	_machine.initial_state = _a
	add_child_autofree(_machine)


func test_enters_initial_state() -> void:
	assert_eq(_machine.current_name(), &"A")
	assert_eq(_a.log, ["enter"] as Array[String])


func test_enters_initial_state_after_owner_ready() -> void:
	var root: ReadyOwner = ReadyOwner.new()
	var machine: StateMachine = StateMachine.new()
	var state: OwnerCheckState = OwnerCheckState.new()
	state.name = "S"
	root.add_child(machine)
	machine.add_child(state)
	machine.owner = root
	state.owner = root
	machine.initial_state = state
	add_child_autofree(root)
	assert_eq(machine.current_name(), &"S")
	assert_true(state.owner_ready_at_enter)


func test_transition_calls_exit_and_enter() -> void:
	watch_signals(_machine)
	_machine.transition_to(&"B")
	assert_eq(_a.log, ["enter", "exit"] as Array[String])
	assert_eq(_b.log, ["enter"] as Array[String])
	assert_signal_emitted_with_parameters(_machine, "state_changed", [&"A", &"B"])


func test_state_request_transitions() -> void:
	_a.request(&"B")
	assert_eq(_machine.current_name(), &"B")


func test_unknown_state_is_ignored() -> void:
	_machine.transition_to(&"Nope")
	assert_eq(_machine.current_name(), &"A")


func test_physics_update_goes_to_current_only() -> void:
	_machine.physics_update(0.016)
	assert_eq(_a.log, ["enter", "update"] as Array[String])
	assert_eq(_b.log, [] as Array[String])
