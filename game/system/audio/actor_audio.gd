class_name ActorAudio
extends AudioStreamPlayer3D
## Sounds of one fighter, chosen by data: a cue when a state starts, and a cue at a moment
## of the animation (footstep, body fall, takeoff). Sounds overlap and do not cut each other.
## The contact sounds (swing, flesh, shield) are in CombatFeel.

#region Constants & Signals
signal cue_played(cue: SoundCue)
#endregion

#region Exports
## State id (node name under the StateMachine) -> sound at the start of that state.
@export var state_cues: Dictionary[StringName, SoundCue] = {}
## Method name of AnimationEvents (for example `footstep`) -> sound at that moment.
@export var event_cues: Dictionary[StringName, SoundCue] = {}
#endregion


#region Lifecycle
func _ready() -> void:
	set_process(false)
	set_physics_process(false)
	if not stream is AudioStreamPolyphonic:
		push_warning("ActorAudio '%s': the stream must be an AudioStreamPolyphonic." % name)
#endregion


#region Public API
## The owner calls this once, in its _ready().
func bind(machine: StateMachine, events: AnimationEvents) -> void:
	machine.state_changed.connect(_on_machine_state_changed)
	events.fired.connect(_on_events_fired)


func play_cue(cue: SoundCue) -> void:
	if cue == null or cue.stream == null:
		return
	if not playing:
		play()
	var playback: AudioStreamPlaybackPolyphonic = get_stream_playback() as AudioStreamPlaybackPolyphonic
	if playback != null:
		playback.play_stream(cue.stream, 0.0, cue.volume_db)
	cue_played.emit(cue)
#endregion


#region Signal Handlers
func _on_machine_state_changed(_from: StringName, to: StringName) -> void:
	play_cue(state_cues.get(to))


func _on_events_fired(method: StringName) -> void:
	play_cue(event_cues.get(method))
#endregion
