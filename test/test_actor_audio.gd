extends GutBaseTest

const AUDIO_SCENE: PackedScene = preload("uid://cactoraudio1a")

var _audio: ActorAudio
var _machine: StateMachine
var _events: AnimationEvents
var _cue: SoundCue


func before_each() -> void:
	_machine = StateMachine.new()
	for id: String in ["Idle", "Roll"]:
		var state: State = State.new()
		state.name = id
		_machine.add_child(state)
	_machine.initial_state = _machine.get_child(0)
	add_child_autofree(_machine)
	_events = AnimationEvents.new()
	add_child_autofree(_events)
	_cue = SoundCue.new()
	_cue.stream = AudioStreamWAV.new()
	_audio = AUDIO_SCENE.instantiate()
	add_child_autofree(_audio)
	_audio.bind(_machine, _events)
	watch_signals(_audio)


func test_state_start_plays_its_cue() -> void:
	_audio.state_cues = {&"Roll": _cue}
	_machine.transition_to(&"Roll")
	assert_signal_emitted_with_parameters(_audio, "cue_played", [_cue])


func test_state_without_a_cue_is_silent() -> void:
	_audio.state_cues = {&"Roll": _cue}
	_machine.transition_to(&"Idle")
	assert_signal_not_emitted(_audio, "cue_played")


func test_animation_moment_plays_its_cue_each_time() -> void:
	_audio.event_cues = {AnimationEvents.METHOD_FOOTSTEP: _cue}
	_events.footstep()
	_events.footstep()
	_events.body_fall()
	assert_signal_emit_count(_audio, "cue_played", 2)
