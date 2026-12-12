class_name Settings
extends RefCounted
## Player settings (U3, U4): mouse sensitivity multiplier, master volume, language, fullscreen, brightness.
## Kept in user://settings.cfg. Game loads them at startup; ui/settings.tscn edits and saves them.

const PATH: String = "user://settings.cfg"
const SECTION: String = "settings"

## Multiplier for Tuning.MOUSE_SENSITIVITY, Tuning.MOUSE_MULTIPLIER_MIN..MAX.
static var mouse: float = 1.0
## Master bus volume, linear 0..1.
static var volume: float = 1.0
## "ru" | "en"; empty until chosen, so the system locale decides.
static var language: String = ""
## Fullscreen by default (project.godot starts fullscreen); false = a window of the base size.
static var fullscreen: bool = true
## Gamma of the 3D picture, Tuning.BRIGHTNESS_MIN..MAX. fx/exposure.gd reads it every frame.
static var brightness: float = 1.0
## False until the player confirms the brightness screen; the menu shows it on first launch.
static var calibrated: bool = false


## Reads the file (missing file = defaults) and applies everything.
static func load_and_apply() -> void:
	var config := ConfigFile.new()
	if config.load(PATH) == OK:
		mouse = config.get_value(SECTION, "mouse", mouse)
		volume = config.get_value(SECTION, "volume", volume)
		language = config.get_value(SECTION, "language", language)
		fullscreen = config.get_value(SECTION, "fullscreen", fullscreen)
		brightness = config.get_value(SECTION, "brightness", brightness)
		calibrated = config.get_value(SECTION, "calibrated", calibrated)
	mouse = clampf(mouse, Tuning.MOUSE_MULTIPLIER_MIN, Tuning.MOUSE_MULTIPLIER_MAX)
	brightness = clampf(brightness, Tuning.BRIGHTNESS_MIN, Tuning.BRIGHTNESS_MAX)
	volume = clampf(volume, 0.0, 1.0)
	apply()


static func apply() -> void:
	AudioServer.set_bus_volume_linear(0, volume)  # bus 0 is always Master
	if not language.is_empty():
		Strings.set_language(language)
	_apply_window()


static func save() -> void:
	var config := ConfigFile.new()
	config.set_value(SECTION, "mouse", mouse)
	config.set_value(SECTION, "volume", volume)
	config.set_value(SECTION, "language", language)
	config.set_value(SECTION, "fullscreen", fullscreen)
	config.set_value(SECTION, "brightness", brightness)
	config.set_value(SECTION, "calibrated", calibrated)
	var err: Error = config.save(PATH)
	if err != OK:
		push_error("Settings: cannot save %s (%s)" % [PATH, error_string(err)])


## Switches between fullscreen and a centred window of the project's base size.
static func _apply_window() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() == mode:
		return
	DisplayServer.window_set_mode(mode)
	if not fullscreen:
		var size := Vector2i(
			ProjectSettings.get_setting("display/window/size/viewport_width"),
			ProjectSettings.get_setting("display/window/size/viewport_height"))
		var screen: Rect2i = DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
		DisplayServer.window_set_size(size)
		DisplayServer.window_set_position(screen.position + (screen.size - size) / 2)


## Radians per pixel of mouse motion, with the player's multiplier.
static func mouse_sensitivity() -> float:
	return Tuning.MOUSE_SENSITIVITY * mouse
