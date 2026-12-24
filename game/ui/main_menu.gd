class_name MainMenu
extends CanvasLayer
## Title screen over a 3D background that the owner adds. It only reports the
## choice: the owner changes the scene or quits. One instance takes one choice.

#region Constants & Signals
signal play_requested
signal quit_requested
#endregion

#region State
var _chosen: bool = false

@onready var _play: MenuItem = %Play
@onready var _quit: MenuItem = %Quit
#endregion


#region Lifecycle
func _ready() -> void:
	_play.pressed.connect(_on_play_pressed)
	_quit.pressed.connect(_on_quit_pressed)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_play.grab_focus()


## The developer console takes the focus and does not give it back.
func _unhandled_input(event: InputEvent) -> void:
	if get_viewport().gui_get_focus_owner() != null:
		return
	if event.is_action_pressed(&"ui_up") or event.is_action_pressed(&"ui_down"):
		_play.grab_focus()
		get_viewport().set_input_as_handled()
#endregion


#region Signal Handlers
func _on_play_pressed() -> void:
	if _chosen:
		return
	_chosen = true
	play_requested.emit()


func _on_quit_pressed() -> void:
	if _chosen:
		return
	_chosen = true
	quit_requested.emit()
#endregion
