extends Control
## Temporary main menu (C1). The final menu with the monster backdrop comes in U3.

@onready var _play: Button = %Play
@onready var _quit: Button = %Quit


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_play.pressed.connect(Game.start_run)
	_quit.pressed.connect(get_tree().quit)
	Strings.language_changed.connect(_refresh_texts)
	_refresh_texts()
	_play.grab_focus()


func _refresh_texts() -> void:
	_play.text = Strings.t(&"menu_play")
	_quit.text = Strings.t(&"menu_quit")
