extends Node
## Autoload "Game": run state, inventory, scene flow (AGENTS.md §5, §6).

signal objective_changed(text_key: StringName)
signal item_picked(item_id: StringName)
signal power_changed(on: bool)
signal lives_changed(remaining: int)
signal player_died
signal player_escaped

const MAIN_SCENE: String = "res://main.tscn"
const MENU_SCENE: String = "res://ui/main_menu.tscn"

var inventory: Array[StringName] = []
var power_on: bool = false:
	set(value):
		if power_on == value:
			return
		power_on = value
		power_changed.emit(power_on)
		_update_objective()
var door_code: String = ""
var deaths: int = 0
var lives: int = 1:
	set(value):
		lives = value
		lives_changed.emit(lives)
var input_locked: bool = false
## The player has read the door code (player/code_spotter.gd). Reset every run.
var code_seen: bool = false

var _objective: StringName = &""


func _ready() -> void:
	Settings.load_and_apply()  # Strings is autoloaded before Game, so the language can be set
	reset()


func has_item(id: StringName) -> bool:
	return inventory.has(id)


## Items may repeat (several bottles); each call adds one.
func add_item(id: StringName) -> void:
	inventory.append(id)
	item_picked.emit(id)
	_update_objective()


## Removes one instance of the item, if present.
func remove_item(id: StringName) -> void:
	var index: int = inventory.find(id)
	if index == -1:
		return
	inventory.remove_at(index)
	_update_objective()


## Called once the player has read the code on the wall; moves the objective on to "Get out".
func mark_code_seen() -> void:
	if code_seen:
		return
	code_seen = true
	_update_objective()


## Starts a fresh run. Does not touch `deaths`.
func reset() -> void:
	lives = 1
	inventory.clear()
	input_locked = false
	code_seen = false
	door_code = "%03d" % randi_range(0, 999)
	_objective = &""
	if power_on:
		power_on = false  # setter emits power_changed and updates the objective
	else:
		_update_objective()


func start_run() -> void:
	reset()
	_change_scene(MAIN_SCENE)


func go_to_menu() -> void:
	input_locked = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_change_scene(MENU_SCENE)


## Key of the current objective, for UI that appears after the last objective_changed.
func get_objective() -> StringName:
	return _objective


func _update_objective() -> void:
	var next: StringName = Objectives.current(inventory, power_on, code_seen)
	if next == _objective:
		return
	_objective = next
	objective_changed.emit(_objective)


func _change_scene(path: String) -> void:
	if not ResourceLoader.exists(path):
		push_warning("Game: scene %s does not exist yet" % path)
		return
	var err: Error = get_tree().change_scene_to_file(path)
	if err != OK:
		push_error("Game: failed to change scene to %s (%s)" % [path, error_string(err)])
