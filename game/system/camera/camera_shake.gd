class_name CameraShake
extends RefCounted
## Trauma-based shake. `add` raises the trauma (0..1). `tick` gives an offset
## that scales with trauma squared, then lowers the trauma. The offset follows
## smooth noise over time, so it does not jump at high frame rates.

## Trauma lost per second.
var decay: float = 0.9
## Offset in meters at full trauma.
var max_offset: float = 0.9
## Noise speed. Higher values shake faster.
var frequency: float = 35.0
var trauma: float = 0.0

var _noise: FastNoiseLite = FastNoiseLite.new()
var _time: float = 0.0


## Shake scale at `distance` from an impact: 1.0 at the center, 0.0 at `radius`
## and beyond. A radius of 0 gives 0.
static func falloff(distance: float, radius: float) -> float:
	if radius <= 0.0:
		return 0.0
	return clampf(1.0 - distance / radius, 0.0, 1.0)


func _init() -> void:
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.frequency = 1.0
	# Fractal octaves add fast detail, which is the jitter this class avoids.
	_noise.fractal_type = FastNoiseLite.FRACTAL_NONE


func add(amount: float) -> void:
	trauma = clampf(trauma + amount, 0.0, 1.0)


func is_active() -> bool:
	return trauma > 0.0


## Offset for this frame (x = horizontal, y = vertical). Zero when inactive.
## `rng` picks a new noise pattern when a shake starts.
func tick(delta: float, rng: RandomNumberGenerator) -> Vector2:
	if trauma <= 0.0:
		_time = 0.0
		return Vector2.ZERO
	if _time == 0.0:
		_noise.seed = rng.randi()
	_time += delta * frequency
	var power: float = trauma * trauma * max_offset
	# The y sample reads a far row of the noise, so the two axes do not match.
	var offset: Vector2 = Vector2(
		clampf(_noise.get_noise_2d(_time, 0.0), -1.0, 1.0),
		clampf(_noise.get_noise_2d(_time, 1000.0), -1.0, 1.0)
	) * power
	trauma = maxf(trauma - decay * delta, 0.0)
	return offset
