extends Node
## A single, irregular dip in one lamp. Keep the original imported energy.

func _ready() -> void:
	var lamp := get_parent() as OmniLight3D
	if not lamp:
		return
	var energy := lamp.light_energy
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	_dip(lamp, energy, rng)


func _dip(lamp: OmniLight3D, energy: float, rng: RandomNumberGenerator) -> void:
	var cycle := create_tween()
	cycle.tween_interval(rng.randf_range(4.0, 10.0))
	cycle.tween_property(lamp, "light_energy", energy * 0.18, 0.09)
	cycle.tween_interval(0.12)
	cycle.tween_property(lamp, "light_energy", energy, 0.34)
	cycle.tween_callback(_dip.bind(lamp, energy, rng))
