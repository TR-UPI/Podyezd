extends Control
## HUD stub (C2): crosshair, interaction prompt, current objective. U1 restyles it.

@onready var _prompt: Label = %Prompt
@onready var _objective: Label = %Objective


func _ready() -> void:
	Game.objective_changed.connect(_show_objective)
	Strings.language_changed.connect(func() -> void: _show_objective(Game.get_objective()))
	_show_objective(Game.get_objective())


func _process(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player")
	var key: StringName = player.get("current_prompt") if player else &""
	_prompt.text = "" if key == &"" else "[E] " + Strings.t(key)


func _show_objective(key: StringName) -> void:
	_objective.text = Strings.t(key) if key != &"" else ""
