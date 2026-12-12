extends Control
## Settings panel (U3, U4): mouse, volume, brightness, fullscreen, language. Changes apply at once and are saved on Back.
## Opened from the main menu with open(); emits closed when the player goes back.

signal closed

const LANGUAGES: Array[String] = ["ru", "en"]
const LANGUAGE_NAMES: Array[String] = ["Русский", "English"]

@onready var _title: Label = %Title
@onready var _mouse_label: Label = %MouseLabel
@onready var _mouse: HSlider = %Mouse
@onready var _mouse_value: Label = %MouseValue
@onready var _volume_label: Label = %VolumeLabel
@onready var _volume: HSlider = %Volume
@onready var _volume_value: Label = %VolumeValue
@onready var _brightness_label: Label = %BrightnessLabel
@onready var _brightness: HSlider = %Brightness
@onready var _brightness_value: Label = %BrightnessValue
@onready var _fullscreen_label: Label = %FullscreenLabel
@onready var _fullscreen: CheckButton = %Fullscreen
@onready var _language_label: Label = %LanguageLabel
@onready var _language: OptionButton = %Language
@onready var _back: Button = %Back


func _ready() -> void:
	hide()
	_mouse.min_value = Tuning.MOUSE_MULTIPLIER_MIN
	_mouse.max_value = Tuning.MOUSE_MULTIPLIER_MAX
	_brightness.min_value = Tuning.BRIGHTNESS_MIN * 100.0
	_brightness.max_value = Tuning.BRIGHTNESS_MAX * 100.0
	for name: String in LANGUAGE_NAMES:
		_language.add_item(name)
	_mouse.value_changed.connect(_on_mouse)
	_volume.value_changed.connect(_on_volume)
	_brightness.value_changed.connect(_on_brightness)
	_fullscreen.toggled.connect(_on_fullscreen)
	_language.item_selected.connect(_on_language)
	_back.pressed.connect(close)
	Strings.language_changed.connect(_refresh_texts)
	_refresh_texts()


func open() -> void:
	_mouse.set_value_no_signal(Settings.mouse)
	_volume.set_value_no_signal(Settings.volume * 100.0)
	_brightness.set_value_no_signal(Settings.brightness * 100.0)
	_fullscreen.set_pressed_no_signal(Settings.fullscreen)
	_language.select(maxi(0, LANGUAGES.find(Strings.language)))
	_refresh_values()
	show()
	_back.grab_focus()


func close() -> void:
	if not visible:
		return
	Settings.save()
	hide()
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel")):
		close()
		get_viewport().set_input_as_handled()


func _on_mouse(value: float) -> void:
	Settings.mouse = value
	_refresh_values()


func _on_volume(value: float) -> void:
	Settings.volume = value / 100.0
	Settings.apply()
	_refresh_values()


## The 3D picture reads Settings.brightness every frame, so the backdrop changes as the slider moves.
func _on_brightness(value: float) -> void:
	Settings.brightness = value / 100.0
	_refresh_values()


func _on_fullscreen(on: bool) -> void:
	Settings.fullscreen = on
	Settings.apply()


func _on_language(index: int) -> void:
	Settings.language = LANGUAGES[index]
	Settings.apply()  # Strings.language_changed refreshes every open screen


func _refresh_values() -> void:
	_mouse_value.text = "x%.2f" % _mouse.value
	_volume_value.text = "%d%%" % roundi(_volume.value)
	_brightness_value.text = "%d%%" % roundi(_brightness.value)


func _refresh_texts() -> void:
	_title.text = Strings.t(&"menu_settings")
	_mouse_label.text = Strings.t(&"settings_mouse")
	_volume_label.text = Strings.t(&"settings_volume")
	_brightness_label.text = Strings.t(&"settings_brightness")
	_fullscreen_label.text = Strings.t(&"settings_fullscreen")
	_language_label.text = Strings.t(&"settings_language")
	_back.text = Strings.t(&"settings_back")
