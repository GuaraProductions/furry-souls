class_name VictoryScreen
extends CanvasLayer
## "INIMIGO DERROTADO" screen. Text in, hold, text out. No black screen, no respawn.
## Timing comes from DeathSequence with the phases it does not need set to zero.

#region Constants & Signals
## Emitted once, when the screen is done and hidden again.
signal sequence_finished
#endregion

#region Exports
@export_group("Times (seconds)")
@export_range(0.0, 10.0, 0.1) var text_in_time: float = 1.0
@export_range(0.0, 10.0, 0.1) var hold_time: float = 3.0
@export_range(0.0, 10.0, 0.1) var fade_out_time: float = 1.0
#endregion

#region State
var _sequence: DeathSequence = DeathSequence.new()

@onready var _band: Control = %Band
@onready var _title: Label = %Title
#endregion


#region Lifecycle
func _ready() -> void:
	_sequence.sequence_finished.connect(_on_sequence_sequence_finished)
	_hide_all()
	visible = false
	set_process(false)


func _process(delta: float) -> void:
	_sequence.advance(delta)
	if _sequence.is_running():
		_apply_visuals()
#endregion


#region Public API
## Starts the sequence from the beginning.
func start() -> void:
	_sequence.set_duration(DeathSequence.Phase.DYING, 0.0)
	_sequence.set_duration(DeathSequence.Phase.GRAYSCALE, 0.0)
	_sequence.set_duration(DeathSequence.Phase.TEXT_IN, text_in_time)
	_sequence.set_duration(DeathSequence.Phase.HOLD, hold_time)
	_sequence.set_duration(DeathSequence.Phase.FADE_OUT, fade_out_time)
	_sequence.set_duration(DeathSequence.Phase.RESPAWN, 0.0)
	visible = true
	_hide_all()
	set_process(true)
	_sequence.start()


func is_playing() -> bool:
	return _sequence.is_running()
#endregion


#region Helpers
func _apply_visuals() -> void:
	var progress: float = _sequence.phase_progress()
	match _sequence.phase:
		DeathSequence.Phase.TEXT_IN:
			_band.modulate.a = progress
			_title.modulate.a = progress
		DeathSequence.Phase.HOLD:
			_band.modulate.a = 1.0
			_title.modulate.a = 1.0
		DeathSequence.Phase.FADE_OUT:
			_band.modulate.a = 1.0 - progress
			_title.modulate.a = 1.0 - progress
		_:
			_hide_all()


func _hide_all() -> void:
	_band.modulate.a = 0.0
	_title.modulate.a = 0.0
#endregion


#region Signal Handlers
func _on_sequence_sequence_finished() -> void:
	_hide_all()
	visible = false
	set_process(false)
	sequence_finished.emit()
#endregion
