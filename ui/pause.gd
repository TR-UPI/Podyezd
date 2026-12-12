extends Control
## Pause menu (U2). Esc pauses the tree and frees the cursor; Esc again or Resume continues,
## "Main menu" leaves the run. Not available while another UI or the death/win flow holds input.

@onready var _title: Label = %Title
@onready var _resume: Button = %Resume
@onready var _menu: Button = %Menu


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	_resume.pressed.connect(close)
	_menu.pressed.connect(Game.go_to_menu)
	Strings.language_changed.connect(_refresh_texts)
	_refresh_texts()


func open() -> void:
	if visible or Game.input_locked:
		return
	show()
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_resume.grab_focus()


func close() -> void:
	if not visible:
		return
	hide()
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"pause"):
		return
	if visible:
		close()
	elif not Game.input_locked:
		open()
	else:
		return
	get_viewport().set_input_as_handled()


func _refresh_texts() -> void:
	_title.text = Strings.t(&"pause_title")
	_resume.text = Strings.t(&"pause_resume")
	_menu.text = Strings.t(&"pause_menu")
