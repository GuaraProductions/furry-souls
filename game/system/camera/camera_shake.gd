class_name CameraShake
extends RefCounted
## Trauma-based shake. `add` raises the trauma (0..1). `tick` gives a random
## offset that scales with trauma squared, then lowers the trauma.

## Trauma lost per second.
var decay: float = 1.5
## Offset in meters at full trauma.
var max_offset: float = 0.25
var trauma: float = 0.0


func add(amount: float) -> void:
	trauma = clampf(trauma + amount, 0.0, 1.0)


func is_active() -> bool:
	return trauma > 0.0


## Offset for this frame (x = horizontal, y = vertical). Zero when inactive.
func tick(delta: float, rng: RandomNumberGenerator) -> Vector2:
	if trauma <= 0.0:
		return Vector2.ZERO
	var power: float = trauma * trauma * max_offset
	var offset: Vector2 = Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)) * power
	trauma = maxf(trauma - decay * delta, 0.0)
	return offset
