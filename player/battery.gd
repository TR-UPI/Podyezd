class_name Battery
extends RefCounted
## Flashlight charge as a pure class (AGENTS.md §11). Seconds of light left.

var charge: float = Tuning.FLASHLIGHT_CHARGE


## Spends delta seconds of light.
func drain(delta: float) -> void:
	charge = maxf(0.0, charge - delta)


## Adds a spare battery. Not capped: a pickup is never wasted.
func add(seconds: float = Tuning.FLASHLIGHT_BATTERY_BONUS) -> void:
	charge += seconds


func is_empty() -> bool:
	return charge <= 0.0


## Below the flicker threshold (20% of a full charge) but not yet empty.
func is_low() -> bool:
	return not is_empty() and fraction() < Tuning.FLASHLIGHT_FLICKER_FRACTION


## 0..1 of a full charge, clamped (for the HUD).
func fraction() -> float:
	return clampf(charge / Tuning.FLASHLIGHT_CHARGE, 0.0, 1.0)
