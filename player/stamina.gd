class_name Stamina
extends RefCounted
## Sprint stamina as a pure class (AGENTS.md §11). The player calls tick() every physics frame.

## 0..1, full at start.
var value: float = 1.0
## True after running dry; cleared once value recovers above Tuning.STAMINA_RESUME_FRACTION.
var exhausted: bool = false


## Advances by delta seconds. Returns true if the player may sprint this frame.
func tick(delta: float, wants_sprint: bool) -> bool:
	var sprinting: bool = wants_sprint and not exhausted and value > 0.0
	if sprinting:
		value -= delta / Tuning.STAMINA_SPRINT_TIME
		if value <= 0.0:
			value = 0.0
			exhausted = true
	else:
		value = minf(1.0, value + delta / Tuning.STAMINA_RECOVER_TIME)
		if exhausted and value >= Tuning.STAMINA_RESUME_FRACTION:
			exhausted = false
	return sprinting
