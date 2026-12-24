class_name MenuItem
extends Button
## One entry of the main and pause menus. The focused entry is the selected one:
## it is bright and has a mark at its left. Moving the mouse over it selects it.

## Tint of an entry that is not selected.
const IDLE_TINT: Color = Color(0.612, 0.655, 0.707)

@onready var _mark: CanvasItem = %Mark


func _ready() -> void:
	focus_entered.connect(_on_self_focus_entered)
	focus_exited.connect(_on_self_focus_exited)
	gui_input.connect(_on_self_gui_input)
	_mark.visible = false
	self_modulate = IDLE_TINT


func _on_self_focus_entered() -> void:
	_mark.visible = true
	self_modulate = Color.WHITE


func _on_self_focus_exited() -> void:
	_mark.visible = false
	self_modulate = IDLE_TINT


## Motion, not `mouse_entered`: a menu that opens under a still cursor must keep
## its default selection.
func _on_self_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and not has_focus():
		grab_focus()
