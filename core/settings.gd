class_name Settings
extends RefCounted
## Player settings (U3): mouse sensitivity multiplier, master volume, language.
## Kept in user://settings.cfg. Game loads them at startup; ui/settings.tscn edits and saves them.

const PATH: String = "user://settings.cfg"
const SECTION: String = "settings"

## Multiplier for Tuning.MOUSE_SENSITIVITY, Tuning.MOUSE_MULTIPLIER_MIN..MAX.
static var mouse: float = 1.0
## Master bus volume, linear 0..1.
static var volume: float = 1.0
## "ru" | "en"; empty until chosen, so the system locale decides.
static var language: String = ""


## Reads the file (missing file = defaults) and applies everything.
static func load_and_apply() -> void:
	var config := ConfigFile.new()
	if config.load(PATH) == OK:
		mouse = config.get_value(SECTION, "mouse", mouse)
		volume = config.get_value(SECTION, "volume", volume)
		language = config.get_value(SECTION, "language", language)
	mouse = clampf(mouse, Tuning.MOUSE_MULTIPLIER_MIN, Tuning.MOUSE_MULTIPLIER_MAX)
	volume = clampf(volume, 0.0, 1.0)
	apply()


static func apply() -> void:
	AudioServer.set_bus_volume_linear(0, volume)  # bus 0 is always Master
	if not language.is_empty():
		Strings.set_language(language)


static func save() -> void:
	var config := ConfigFile.new()
	config.set_value(SECTION, "mouse", mouse)
	config.set_value(SECTION, "volume", volume)
	config.set_value(SECTION, "language", language)
	var err: Error = config.save(PATH)
	if err != OK:
		push_error("Settings: cannot save %s (%s)" % [PATH, error_string(err)])


## Radians per pixel of mouse motion, with the player's multiplier.
static func mouse_sensitivity() -> float:
	return Tuning.MOUSE_SENSITIVITY * mouse
