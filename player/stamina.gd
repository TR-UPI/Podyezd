class_name Stamina
extends RefCounted
## Sprint stamina as a pure class (AGENTS.md §11). The player calls tick() every physics frame.

## 0..1, full at start.
var value: float = 1.0
## True after running dry (or stopping below STAMINA_MIN_START_FRACTION); cleared at STAMINA_RESUME_FRACTION.
var exhausted: bool = false

var _regen_delay: float = 0.0
var _was_sprinting: bool = false


## Advances by delta seconds. Returns true if the player may sprint this frame.
func tick(delta: float, wants_sprint: bool, recover_scale: float = 1.0) -> bool:
	if not wants_sprint:
		if _was_sprinting and value < Tuning.STAMINA_MIN_START_FRACTION:
			exhausted = true
		_was_sprinting = false
	elif not _was_sprinting and value < Tuning.STAMINA_MIN_START_FRACTION:
		exhausted = true

	var sprinting: bool = wants_sprint and not exhausted and value > 0.0
	if sprinting:
		if not _was_sprinting:
			value = maxf(0.0, value - Tuning.SPRINT_START_COST)
		_was_sprinting = true
		_regen_delay = Tuning.STAMINA_REGEN_DELAY
		value -= delta / Tuning.STAMINA_SPRINT_TIME
		if value <= 0.0:
			value = 0.0
			exhausted = true
			_was_sprinting = false
	else:
		_was_sprinting = false
		if _regen_delay > 0.0:
			_regen_delay = maxf(0.0, _regen_delay - delta)
		else:
			value = minf(1.0, value + (delta * recover_scale) / Tuning.STAMINA_RECOVER_TIME)
			if exhausted and value >= Tuning.STAMINA_RESUME_FRACTION:
				exhausted = false
	return sprinting
