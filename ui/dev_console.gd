extends PanelContainer
## Per-run commands only. No script evaluation or persisted settings.

var actor: CharacterBody3D
var tenant: CharacterBody3D
var field := LineEdit.new()
var log_view := RichTextLabel.new()
var modes := Label.new()
var history: Array[String] = []
var cursor := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	offset_bottom = 322
	var background := StyleBoxFlat.new()
	background.bg_color = Color("0b1114f7")
	background.border_color = Color("9ebc9c")
	background.border_width_bottom = 2
	background.set_content_margin_all(18.0)
	add_theme_stylebox_override("panel", background)
	var column := VBoxContainer.new()
	add_child(column)
	column.add_theme_constant_override("separation", 9)
	var header := HBoxContainer.new()
	column.add_child(header)
	var title := Label.new()
	title.text = Strings.t(&"dev_title")
	title.modulate = Color("f1cf94")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var close_hint := Label.new()
	close_hint.text = Strings.t(&"dev_close")
	header.add_child(close_hint)
	column.add_child(modes)
	modes.modulate = Color("a4d6b7")
	log_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	log_view.scroll_following = true
	log_view.selection_enabled = true
	column.add_child(log_view)
	column.add_child(field)
	field.placeholder_text = "> help"
	field.max_length = 96
	field.keep_editing_on_text_submit = true
	field.text_submitted.connect(_submit)
	_print(_help())

func _help() -> String:
	return Strings.t(&"dev_help") + "\n" + Strings.t(&"dev_invisible")

func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var key := event as InputEventKey
	var toggle := key.keycode == KEY_F1 or key.physical_keycode == KEY_QUOTELEFT
	if not visible:
		if not toggle or get_tree().paused or Game.input_locked or not actor.get("is_alive"):
			return
		Game.input_locked = true
		get_tree().paused = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		show()
		_refresh()
		cursor = history.size()
		field.grab_focus()
	elif toggle or key.keycode == KEY_ESCAPE:
		field.release_focus()
		field.clear()
		hide()
		Game.input_locked = false
		get_tree().paused = false
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif key.keycode in [KEY_UP, KEY_DOWN]:
		cursor = clampi(cursor + (-1 if key.keycode == KEY_UP else 1), 0, history.size())
		field.text = history[cursor] if cursor < history.size() else ""
		field.caret_column = field.text.length()
	else:
		return
	get_viewport().set_input_as_handled()

func _refresh() -> void:
	modes.text = "GOD  %s      NOCLIP  %s      INVISIBLE  %s" % [
		"ON" if actor.get("god_mode") else "OFF", "ON" if actor.get("noclip") else "OFF",
		"ON" if tenant.get("ignore_player") else "OFF"]

func _print(message: String) -> void:
	log_view.add_text(message + "\n")

func _submit(raw: String) -> void:
	field.clear()
	field.grab_focus()
	var line := raw.strip_edges().to_lower()
	if line.is_empty():
		return
	if history.is_empty() or history.back() != line:
		history.append(line)
		if history.size() > 64:
			history.pop_front()
	cursor = history.size()
	_print("> " + line)
	var result := _execute(line.split(" ", false))
	if not result.is_empty():
		_print(result)
	_refresh()

func _execute(args: PackedStringArray) -> String:
	var invalid := Strings.t(&"dev_invalid")
	match args[0]:
		"god", "noclip", "invisible", "invis":
			if args.size() > 2 or (args.size() == 2 and args[1] not in ["on", "off", "1", "0"]):
				return invalid
			var invisible := args[0] in ["invisible", "invis"]
			var current: bool = tenant.get("ignore_player") if invisible else actor.get("god_mode" if args[0] == "god" else "noclip")
			var enabled: bool = not current if args.size() == 1 else args[1] in ["on", "1"]
			if invisible:
				tenant.call("set_ignore_player", enabled)
			elif args[0] == "noclip":
				if not actor.call("set_flight", enabled):
					return Strings.t(&"dev_blocked")
			else:
				actor.set("god_mode", enabled)
			return args[0] + (" ON" if enabled else " OFF")
		"give":
			if args.size() not in [2, 3] or args[1] != "bottle":
				return invalid
			var count := 1
			if args.size() == 3:
				if not args[2].is_valid_int():
					return invalid
				count = args[2].to_int()
			if count < 1 or count > 99:
				return invalid
			for i in count:
				Game.add_item(&"bottle")
			return "%s  %d" % [Strings.t(&"dev_bottles"), Game.inventory.count(&"bottle")]
	if args.size() != 1:
		return invalid
	match args[0]:
		"return":
			actor.call("set_flight", false, true)
			return "noclip OFF"
		"status":
			return Strings.t(&"dev_status") % [actor.global_position.snapped(Vector3.ONE * 0.01), Game.lives,
				Game.inventory.count(&"bottle"), tenant.global_position.snapped(Vector3.ONE * 0.01),
				tenant.call("get_state"), tenant.get("stun_left")]
		"clear":
			log_view.clear()
			return ""
		"help":
			return _help()
	return invalid
