class_name Keypad
extends Control
## Intercom keypad overlay (I3). Lives in Overlays (main.tscn) hidden; the intercom calls open().
## Three digits + Enter. Mouse or keyboard (0-9, Backspace, Enter); Esc or Cancel closes.

## Emitted when the right code is entered. The overlay stays up; the win flow takes over.
signal code_accepted

const CODE_LENGTH: int = 3
const ERROR_TIME: float = 0.8

var entered: String = ""

var _locked_out: bool = false  # briefly after a wrong code
var _error_id: int = 0

@onready var _title: Label = %Title
@onready var _display: Label = %Display
@onready var _grid: GridContainer = %Grid
@onready var _beep: AudioStreamPlayer = $Beep
@onready var _click: AudioStreamPlayer = $Click

var _enter_button: Button
var _cancel_button: Button


func _ready() -> void:
	add_to_group(&"keypad")
	hide()
	for label: String in ["1", "2", "3", "4", "5", "6", "7", "8", "9", "", "0", ""]:
		var button := Button.new()
		button.custom_minimum_size = Vector2(72, 56)
		button.focus_mode = Control.FOCUS_NONE
		if label.is_empty():
			if _cancel_button == null:
				_cancel_button = button
				button.pressed.connect(close)
			else:
				_enter_button = button
				button.pressed.connect(submit)
		else:
			button.text = label
			button.pressed.connect(press_digit.bind(label))
		_grid.add_child(button)
	Strings.language_changed.connect(_refresh_texts)
	_refresh_texts()


func open() -> void:
	_error_id += 1
	entered = ""
	_locked_out = false
	_refresh_display()
	show()
	Game.input_locked = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close() -> void:
	if not visible:
		return
	_error_id += 1
	hide()
	Game.input_locked = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func press_digit(digit: String) -> void:
	if _locked_out or entered.length() >= CODE_LENGTH:
		return
	entered += digit
	_click.play()
	_refresh_display()


func erase() -> void:
	if _locked_out or entered.is_empty():
		return
	entered = entered.left(-1)
	_refresh_display()


func submit() -> void:
	if _locked_out or entered.length() < CODE_LENGTH:
		return
	if entered == Game.door_code:
		_locked_out = true
		_display.text = "OK"
		code_accepted.emit()
		return
	_beep.play()
	_locked_out = true
	_error_id += 1
	var error_id: int = _error_id
	_display.text = "- - -"
	await get_tree().create_timer(ERROR_TIME).timeout
	if error_id != _error_id:
		return
	_locked_out = false
	entered = ""
	_refresh_display()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed(&"pause"):
		close()
		get_viewport().set_input_as_handled()
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	var code: Key = key.physical_keycode
	if code >= KEY_0 and code <= KEY_9:
		press_digit(str(code - KEY_0))
	elif code >= KEY_KP_0 and code <= KEY_KP_9:
		press_digit(str(code - KEY_KP_0))
	elif code == KEY_BACKSPACE:
		erase()
	elif code == KEY_ENTER or code == KEY_KP_ENTER:
		submit()
	else:
		return
	get_viewport().set_input_as_handled()


func _refresh_display() -> void:
	var shown := ""
	for i in CODE_LENGTH:
		shown += (entered[i] if i < entered.length() else "_") + (" " if i < CODE_LENGTH - 1 else "")
	_display.text = shown


func _refresh_texts() -> void:
	_title.text = Strings.t(&"keypad_title")
	_enter_button.text = Strings.t(&"keypad_enter")
	_cancel_button.text = Strings.t(&"keypad_cancel")
