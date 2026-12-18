class_name DeathSequence
extends RefCounted
## Pure timing logic of the death screen. No node, no screen. The owner calls `advance(delta)`.
## No input skips the sequence.

#region Constants & Signals
## Tolerance for float sums such as 1.9 + 0.1.
const EPSILON: float = 0.0001

enum Phase { DYING, GRAYSCALE, TEXT_IN, HOLD, FADE_OUT, RESPAWN, DONE }

## Emitted each time a phase starts, including DONE.
signal phase_changed(phase: Phase)
## Emitted once, when RESPAWN starts (8 s with the default times).
signal reset_point_reached
## Emitted once, when DONE starts (9 s with the default times).
signal sequence_finished
#endregion

#region State
## Duration in seconds of each phase, in `Phase` order. DONE has no duration.
var durations: Dictionary[Phase, float] = {
	Phase.DYING: 2.0,
	Phase.GRAYSCALE: 1.0,
	Phase.TEXT_IN: 1.0,
	Phase.HOLD: 3.0,
	Phase.FADE_OUT: 1.0,
	Phase.RESPAWN: 1.0,
}

var phase: Phase = Phase.DONE
var _phase_time: float = 0.0
var _running: bool = false
#endregion


#region Public API
## Starts (or restarts) the sequence at DYING.
func start() -> void:
	_running = true
	_phase_time = 0.0
	_enter_phase(Phase.DYING)


func is_running() -> bool:
	return _running


## Sets the duration of one phase. Negative values become 0.
func set_duration(of_phase: Phase, seconds: float) -> void:
	if durations.has(of_phase):
		durations[of_phase] = maxf(seconds, 0.0)


func total_time() -> float:
	var total: float = 0.0
	for seconds: float in durations.values():
		total += seconds
	return total


## Moves the clock forward. A large delta crosses several phases in order.
func advance(delta: float) -> void:
	if not _running:
		return
	var remaining: float = maxf(delta, 0.0)
	while _running:
		var left: float = durations[phase] - _phase_time
		if remaining < left - EPSILON:
			_phase_time += remaining
			return
		remaining -= left
		_phase_time = 0.0
		_enter_phase(phase + 1 as Phase)


## Progress of the current phase from 0.0 to 1.0. DONE and a stopped sequence give 1.0.
func phase_progress() -> float:
	if not _running:
		return 1.0
	var length: float = durations[phase]
	if length <= 0.0:
		return 1.0
	return clampf(_phase_time / length, 0.0, 1.0)
#endregion


#region Helpers
func _enter_phase(new_phase: Phase) -> void:
	phase = new_phase
	phase_changed.emit(new_phase)
	if new_phase == Phase.RESPAWN:
		reset_point_reached.emit()
	elif new_phase == Phase.DONE:
		_running = false
		sequence_finished.emit()
#endregion
