class_name DeathScreen
extends CanvasLayer
## "VOCÊ MORREU" screen. Plays the DeathSequence with visuals. No input skips it.

#region Constants & Signals
## Emitted when the respawn phase starts. The owner resets the area here.
signal reset_point_reached
## Emitted when the screen is done and hidden again.
signal sequence_finished

const GRAYSCALE_PARAM: StringName = &"amount"
#endregion

#region Exports
@export_group("Times (seconds)")
@export_range(0.0, 10.0, 0.1) var dying_time: float = 2.0
@export_range(0.0, 10.0, 0.1) var grayscale_time: float = 1.0
@export_range(0.0, 10.0, 0.1) var text_in_time: float = 1.0
@export_range(0.0, 10.0, 0.1) var hold_time: float = 3.0
@export_range(0.0, 10.0, 0.1) var fade_out_time: float = 1.0
@export_range(0.0, 10.0, 0.1) var respawn_time: float = 1.0
#endregion

#region State
var _sequence: DeathSequence = DeathSequence.new()

@onready var _grayscale: ColorRect = %Grayscale
@onready var _band: Control = %Band
@onready var _title: Label = %Title
@onready var _fade: ColorRect = %Fade
#endregion


#region Lifecycle
func _ready() -> void:
	_sequence.phase_changed.connect(_on_sequence_phase_changed)
	_sequence.reset_point_reached.connect(_on_sequence_reset_point_reached)
	_sequence.sequence_finished.connect(_on_sequence_sequence_finished)
	_hide_all()
	set_process(false)


func _process(delta: float) -> void:
	_sequence.advance(delta)
	if _sequence.is_running():
		_apply_visuals()
#endregion


#region Public API
## Starts the sequence from the beginning.
func start() -> void:
	_sequence.set_duration(DeathSequence.Phase.DYING, dying_time)
	_sequence.set_duration(DeathSequence.Phase.GRAYSCALE, grayscale_time)
	_sequence.set_duration(DeathSequence.Phase.TEXT_IN, text_in_time)
	_sequence.set_duration(DeathSequence.Phase.HOLD, hold_time)
	_sequence.set_duration(DeathSequence.Phase.FADE_OUT, fade_out_time)
	_sequence.set_duration(DeathSequence.Phase.RESPAWN, respawn_time)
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
		DeathSequence.Phase.DYING:
			_hide_all()
		DeathSequence.Phase.GRAYSCALE:
			_set_gray(progress)
			_band.modulate.a = progress
			_title.modulate.a = 0.0
			_fade.color.a = 0.0
		DeathSequence.Phase.TEXT_IN:
			_set_gray(1.0)
			_band.modulate.a = 1.0
			_title.modulate.a = progress
			_fade.color.a = 0.0
		DeathSequence.Phase.HOLD:
			_set_gray(1.0)
			_band.modulate.a = 1.0
			_title.modulate.a = 1.0
			_fade.color.a = 0.0
		DeathSequence.Phase.FADE_OUT:
			_fade.color.a = progress
		DeathSequence.Phase.RESPAWN:
			_fade.color.a = 1.0 - progress


func _set_gray(amount: float) -> void:
	var material: ShaderMaterial = _grayscale.material as ShaderMaterial
	material.set_shader_parameter(GRAYSCALE_PARAM, amount)
	_grayscale.visible = amount > 0.0


func _hide_all() -> void:
	_grayscale.visible = false
	_band.modulate.a = 0.0
	_title.modulate.a = 0.0
	_fade.color.a = 0.0
#endregion


#region Signal Handlers
func _on_sequence_phase_changed(phase: DeathSequence.Phase) -> void:
	if phase == DeathSequence.Phase.RESPAWN:
		# The black layer covers the screen here, so the colored effects go away.
		_grayscale.visible = false
		_band.modulate.a = 0.0
		_title.modulate.a = 0.0
		_fade.color.a = 1.0


func _on_sequence_reset_point_reached() -> void:
	reset_point_reached.emit()


func _on_sequence_sequence_finished() -> void:
	_hide_all()
	visible = false
	set_process(false)
	sequence_finished.emit()
#endregion
