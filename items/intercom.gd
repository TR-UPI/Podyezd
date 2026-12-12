extends StaticBody3D
## Intercom (I3). Dead without power; with power it opens the keypad overlay (ui/keypad.tscn).
## The right code opens the exit door and emits Game.player_escaped.

const WIN_SCREEN: String = "res://ui/win_screen.tscn"
const WIN_HOLD: float = 4.0  # AGENTS.md §1: "Ты выбрался" for 4 s, then the menu

var escaped: bool = false


func get_prompt() -> StringName:
	if escaped:
		return &""
	return &"prompt_intercom" if Game.power_on else &"prompt_broken"


func interact(_player: Node) -> void:
	if escaped or not Game.power_on:
		return
	var keypad := get_tree().get_first_node_in_group(&"keypad")
	if keypad == null:
		push_warning("intercom: no keypad in the scene (ui/keypad.tscn under Overlays)")
		return
	if not keypad.is_connected(&"code_accepted", _on_code_accepted):
		keypad.connect(&"code_accepted", _on_code_accepted)
	keypad.call(&"open")


func _on_code_accepted() -> void:
	if escaped:
		return
	escaped = true
	for node in get_tree().get_nodes_in_group(&"interactable"):
		if node.get(&"is_exit") == true and node.has_method(&"open"):
			node.call(&"open")
	Game.player_escaped.emit()
	# Until U2 adds the win screen nothing else leaves the level.
	if not ResourceLoader.exists(WIN_SCREEN):
		get_tree().create_timer(WIN_HOLD).timeout.connect(Game.go_to_menu)
