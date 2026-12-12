class_name PlayerFlashlight
extends SpotLight3D
## Flashlight on the player camera: drains a Battery while switched on, flickers when low,
## dies at zero. Picking up a battery adds charge and consumes the inventory item.

## Charge 0..1 of a full battery and whether the bulb burns. Emitted when either changes.
signal changed(fraction: float, lit: bool)

## Test scenes speed up the drain (the player test uses 10).
@export var drain_scale: float = 1.0

var battery: Battery = Battery.new()
## What the player asked for with the key. The light burns only if there is charge too.
var switched_on: bool = false

var _energy: float
var _flicker_left: float = 0.0
var _last_fraction: float = -1.0
var _last_lit: bool = false


func _ready() -> void:
	_energy = light_energy
	visible = false
	Game.item_picked.connect(_on_item_picked)


## True while the bulb is actually burning (switched on and charged); short flicker gaps count as on.
func is_lit() -> bool:
	return switched_on and not battery.is_empty()


func toggle() -> void:
	switched_on = not switched_on
	_flicker_left = 0.0
	_refresh()


func _process(delta: float) -> void:
	if is_lit():
		battery.drain(delta * drain_scale)
	_refresh()
	if is_lit() and battery.is_low():
		_flicker(delta)
	_report()


## Emits `changed` when the bar would visibly move (0.5% steps) or the light turns on/off.
func _report() -> void:
	var fraction: float = battery.fraction()
	if is_lit() != _last_lit or absf(fraction - _last_fraction) >= 0.005:
		_last_fraction = fraction
		_last_lit = is_lit()
		changed.emit(fraction, _last_lit)


func _refresh() -> void:
	if not is_lit():
		visible = false
	elif not battery.is_low():
		visible = true
		light_energy = _energy


## Random dropouts that get more frequent as the charge runs out.
func _flicker(delta: float) -> void:
	_flicker_left -= delta
	if _flicker_left > 0.0:
		return
	var depletion: float = 1.0 - battery.fraction() / Tuning.FLASHLIGHT_FLICKER_FRACTION
	visible = randf() > lerpf(0.1, 0.6, depletion)
	light_energy = _energy * randf_range(0.4, 1.0)
	_flicker_left = randf_range(0.04, 0.25)


func _on_item_picked(id: StringName) -> void:
	if id != &"battery":
		return
	battery.add()
	Game.remove_item(&"battery")
	_refresh()
