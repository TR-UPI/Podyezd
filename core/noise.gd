extends Node
## Autoload "Noise": anything that makes a sound the monster can hear (AGENTS.md §6).

signal noise_emitted(position: Vector3, radius: float)

## Print every noise to Output. Turned on by test scenes only.
var log_noise: bool = false


func emit(position: Vector3, radius: float) -> void:
	if radius <= 0.0:
		return
	if log_noise:
		print("noise r=%s at %s" % [radius, position])
	noise_emitted.emit(position, radius)
