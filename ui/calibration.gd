extends Control
## Brightness calibration (U4), shown by the main menu until the player confirms it once.
## Two figures on black: the left one should stay barely visible, the right one should vanish.
## Their grey goes through the same gamma as fx/psx_post.gdshader, so they match the game.

signal closed

## Silhouette of a standing man, in units of the figure width; (0, 0) is the top-left corner.
const FIGURE: PackedVector2Array = [
	Vector2(0.38, 0.00), Vector2(0.62, 0.00), Vector2(0.66, 0.12), Vector2(0.60, 0.21),
	Vector2(0.92, 0.27), Vector2(1.00, 0.70), Vector2(0.88, 0.71), Vector2(0.80, 0.40),
	Vector2(0.78, 1.60), Vector2(0.58, 1.60), Vector2(0.52, 0.86), Vector2(0.46, 0.86),
	Vector2(0.40, 1.60), Vector2(0.20, 1.60), Vector2(0.22, 0.40), Vector2(0.12, 0.71),
	Vector2(0.00, 0.70), Vector2(0.08, 0.27), Vector2(0.40, 0.21), Vector2(0.34, 0.12),
]
const FIGURE_WIDTH: float = 80.0

@onready var _title: Label = %Title
@onready var _figures: Control = %Figures
@onready var _hint: Label = %Hint
@onready var _slider: HSlider = %Slider
@onready var _value: Label = %Value
@onready var _done: Button = %Done


func _ready() -> void:
	hide()
	_slider.min_value = Tuning.BRIGHTNESS_MIN * 100.0
	_slider.max_value = Tuning.BRIGHTNESS_MAX * 100.0
	_slider.value_changed.connect(_on_slider)
	_done.pressed.connect(close)
	_figures.draw.connect(_draw_figures)
	Strings.language_changed.connect(_refresh_texts)
	_refresh_texts()


func open() -> void:
	_slider.set_value_no_signal(Settings.brightness * 100.0)
	_refresh_value()
	show()
	_slider.grab_focus()


## Confirms the current brightness; the menu will not ask again.
func close() -> void:
	if not visible:
		return
	Settings.calibrated = true
	Settings.save()
	hide()
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel")):
		close()
		get_viewport().set_input_as_handled()


## Grey of a calibration figure after the game's gamma (see fx/psx_post.gdshader).
static func shade(level: float, brightness: float) -> float:
	return pow(level, 1.0 / brightness)


func _on_slider(value: float) -> void:
	Settings.brightness = value / 100.0
	_refresh_value()


func _refresh_value() -> void:
	_value.text = "%d%%" % roundi(_slider.value)
	_figures.queue_redraw()


func _draw_figures() -> void:
	var height: float = FIGURE_WIDTH * 1.6
	var top: float = (_figures.size.y - height) * 0.5
	var levels: Array[float] = [Tuning.CALIBRATION_VISIBLE, Tuning.CALIBRATION_HIDDEN]
	for i in levels.size():
		var grey: float = shade(levels[i], Settings.brightness)
		var left: float = _figures.size.x * (0.3 + 0.4 * i) - FIGURE_WIDTH * 0.5
		var points := PackedVector2Array()
		for point: Vector2 in FIGURE:
			points.append(Vector2(left, top) + point * FIGURE_WIDTH)
		_figures.draw_colored_polygon(points, Color(grey, grey, grey))


func _refresh_texts() -> void:
	_title.text = Strings.t(&"calibration_title")
	_hint.text = Strings.t(&"calibration_hint")
	_done.text = Strings.t(&"calibration_done")
