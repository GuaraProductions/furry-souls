class_name PauseMenu
extends CanvasLayer
## Pause screen. It pauses the tree while open. The owner decides when to open
## it; the pause action closes it. It only reports "restart" and "quit".

#region Constants & Signals
## Both are emitted after the menu closed, so the tree is not paused.
signal restart_requested
signal quit_to_menu_requested
#endregion

#region Exports
@export_group("Input")
## Provides the pause action.
@export var controls: PlayerControls
#endregion

#region State
var _open: bool = false

@onready var _continue: MenuItem = %Continue
@onready var _restart: MenuItem = %Restart
@onready var _quit: MenuItem = %Quit
#endregion


#region Lifecycle
func _ready() -> void:
	if controls == null:
		push_warning("PauseMenu: controls is not set; the pause key does not close the menu.")
	else:
		for action: StringName in controls.missing_actions():
			push_warning("PauseMenu: action '%s' is not in the InputMap." % action)
	visible = false
	_continue.pressed.connect(_on_continue_pressed)
	_restart.pressed.connect(_on_restart_pressed)
	_quit.pressed.connect(_on_quit_pressed)


func _exit_tree() -> void:
	if _open:
		_open = false
		get_tree().paused = false


func _unhandled_input(event: InputEvent) -> void:
	if not _open:
		return
	if controls != null and event.is_action_pressed(controls.pause):
		get_viewport().set_input_as_handled()
		close()
		return
	## The developer console takes the focus and does not give it back.
	if get_viewport().gui_get_focus_owner() != null:
		return
	if event.is_action_pressed(&"ui_up") or event.is_action_pressed(&"ui_down"):
		_continue.grab_focus()
		get_viewport().set_input_as_handled()
#endregion


#region Public API
func open() -> void:
	if _open:
		return
	_open = true
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_continue.grab_focus()


func close() -> void:
	if not _open:
		return
	_open = false
	visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func is_open() -> bool:
	return _open
#endregion


#region Signal Handlers
func _on_continue_pressed() -> void:
	close()


func _on_restart_pressed() -> void:
	if not _open:
		return
	close()
	restart_requested.emit()


func _on_quit_pressed() -> void:
	if not _open:
		return
	close()
	quit_to_menu_requested.emit()
#endregion
