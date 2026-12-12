extends Control
## HUD stub (C2): crosshair, interaction prompt, current objective. U1 restyles it.

@onready var _prompt: Label = %Prompt
@onready var _objective: Label = %Objective

var _player_hooked: bool = false
var _prompt_key: StringName = &""


func _ready() -> void:
	Game.objective_changed.connect(_show_objective)
	Strings.language_changed.connect(func() -> void:
		_show_objective(Game.get_objective())
		_show_prompt(_prompt_key))
	_show_objective(Game.get_objective())


func _process(_delta: float) -> void:
	# The player may be added after the HUD; hook up once it appears.
	if _player_hooked:
		return
	var player := get_tree().get_first_node_in_group(&"player")
	if player and player.has_signal(&"prompt_changed"):
		player.connect(&"prompt_changed", _show_prompt)
		_show_prompt(player.get("current_prompt"))
		_player_hooked = true
		set_process(false)


func _show_prompt(key: StringName) -> void:
	_prompt_key = key
	_prompt.text = "" if key == &"" else "[E] " + Strings.t(key)


func _show_objective(key: StringName) -> void:
	_objective.text = Strings.t(key) if key != &"" else ""
