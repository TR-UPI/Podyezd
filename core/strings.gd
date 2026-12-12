extends Node
## Autoload "Strings": RU/EN texts from data/strings.json (AGENTS.md §6).

signal language_changed

const STRINGS_PATH: String = "res://data/strings.json"
const LANGUAGES: Array[String] = ["ru", "en"]

var language: String = "ru"

var _table: Dictionary = {}


func _ready() -> void:
	language = "ru" if OS.get_locale_language() == "ru" else "en"
	_load()


## Returns the text for `key` in the current language.
## A missing key or translation returns the key itself, so gaps are visible on screen.
func t(key: StringName) -> String:
	var entry: Variant = _table.get(String(key))
	if entry is Dictionary:
		var text: Variant = (entry as Dictionary).get(language)
		if text is String and not (text as String).is_empty():
			return text
	return String(key)


## True if `key` exists in data/strings.json (lets callers fall back to a generic key).
func has(key: StringName) -> bool:
	return _table.has(String(key))


func set_language(lang: String) -> void:
	if not LANGUAGES.has(lang):
		push_warning("Strings: unknown language '%s'" % lang)
		return
	if lang == language:
		return
	language = lang
	language_changed.emit()


func _load() -> void:
	var file: FileAccess = FileAccess.open(STRINGS_PATH, FileAccess.READ)
	if file == null:
		push_error("Strings: cannot open %s" % STRINGS_PATH)
		return
	var data: Variant = JSON.parse_string(file.get_as_text())
	if data is Dictionary:
		_table = data
	else:
		push_error("Strings: %s is not a JSON object" % STRINGS_PATH)
