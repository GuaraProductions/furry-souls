class_name StateMachine
extends Node
## Holds State children. The owner calls `physics_update` and `handle_input` (calls down).
## The machine does not process by itself.

#region Constants & Signals
signal state_changed(from: StringName, to: StringName)
#endregion

#region Exports
@export var initial_state: State
#endregion

#region State
var current: State
var _states: Dictionary[StringName, State] = {}
#endregion


#region Lifecycle
func _ready() -> void:
	set_process(false)
	set_physics_process(false)
	for child: Node in get_children():
		if child is State:
			var state: State = child
			_states[state.name] = state
			state.transition_requested.connect(_on_state_transition_requested)
	if initial_state == null:
		push_warning("StateMachine '%s': initial_state is null." % name)
		return
	# States call the owner on enter. Wait until the owner's @onready vars are set.
	if owner != null and not owner.is_node_ready():
		await owner.ready
		if not is_instance_valid(self):
			return
	current = initial_state
	current.enter({})
#endregion


#region Public API
func transition_to(to: StringName, msg: Dictionary = {}) -> void:
	if not _states.has(to):
		push_warning("StateMachine '%s': no state '%s'." % [name, to])
		return
	var from: StringName = current.name if current != null else &""
	if GameLogger.is_enabled(LogCategory.AI, LogEntry.Level.DEBUG):
		var owner_name: String = owner.name if owner != null else String(name)
		GameLogger.debug(LogCategory.AI, "%s: %s -> %s" % [owner_name, from, to])
	if current != null:
		current.exit()
	current = _states[to]
	current.enter(msg)
	state_changed.emit(from, to)


func physics_update(delta: float) -> void:
	if current != null:
		current.physics_update(delta)


func handle_input(event: InputEvent) -> void:
	if current != null:
		current.handle_input(event)


func current_name() -> StringName:
	return current.name if current != null else &""


func has_state(state_name: StringName) -> bool:
	return _states.has(state_name)
#endregion


#region Signal Handlers
func _on_state_transition_requested(to: StringName, msg: Dictionary) -> void:
	transition_to(to, msg)
#endregion
