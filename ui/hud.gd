extends Control
## HUD (U1), drawn at full resolution over the 320x240 world (AGENTS.md §7).
## Objective, flashlight charge, stamina (only when not full), interaction prompt, crosshair,
## and the bottle throw hint (I5) while bottles are carried.
## Everything updates from signals; _process only runs until the player is found.
## The HUD covers only the letterboxed 4:3 picture, never the black bars beside it.

const LOW_LIGHT: Color = Color(0.9, 0.25, 0.2)
const LIGHT_ON: Color = Color(0.95, 0.85, 0.45)
const LIGHT_OFF: Color = Color(0.45, 0.42, 0.3)
const DOT_IDLE: Color = Color(1, 1, 1, 0.35)
const DOT_ACTIVE: Color = Color(1, 1, 1, 0.9)

@onready var _objective: Label = %Objective
@onready var _prompt: Label = %Prompt
@onready var _dot: ColorRect = %Dot
@onready var _light_label: Label = %LightLabel
@onready var _light_bar: ProgressBar = %LightBar
@onready var _stamina_box: Control = %StaminaBox
@onready var _stamina_label: Label = %StaminaLabel
@onready var _stamina_bar: ProgressBar = %StaminaBar
@onready var _bottles: Label = %Bottles

var _lives := Label.new()
var _reply := Label.new()
var _speaking_flat := 0
var _player: Node = null
var _prompt_key: StringName = &""
var _objective_key: StringName = &""
var _light_fill: StyleBoxFlat
var _stamina_shown: bool = false
var _stamina_tween: Tween


func _ready() -> void:
	add_to_group(&"resident_subtitles")
	add_child(_reply)
	_reply.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_reply.offset_left = 28
	_reply.offset_right = -28
	_reply.offset_top = -192
	_reply.offset_bottom = -108
	_reply.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_reply.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_reply.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_reply.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reply.add_theme_font_size_override("font_size", 15)
	_reply.modulate = Color("efdfbf")
	_reply.hide()
	_lives.position = Vector2(32, 62)
	_lives.add_theme_font_size_override("font_size", 15)
	add_child(_lives)
	Game.lives_changed.connect(_show_lives)
	_light_fill = (_light_bar.get_theme_stylebox(&"fill") as StyleBoxFlat).duplicate()
	_light_bar.add_theme_stylebox_override(&"fill", _light_fill)
	_stamina_box.modulate.a = 0.0
	get_viewport().size_changed.connect(_fit_picture)
	_fit_picture()
	Game.objective_changed.connect(_show_objective)
	Game.item_picked.connect(func(_id: StringName) -> void: _show_bottles())
	Strings.language_changed.connect(_refresh_texts)
	_objective_key = Game.get_objective()
	_refresh_texts()


func _process(_delta: float) -> void:
	# The player may be added after the HUD; hook up once it appears, then stop processing.
	var player := get_tree().get_first_node_in_group(&"player")
	if player == null or not player.has_signal(&"light_changed"):
		return
	_player = player
	player.connect(&"prompt_changed", _show_prompt)
	player.connect(&"stamina_changed", _show_stamina)
	player.connect(&"light_changed", _show_light)
	player.connect(&"died", hide)
	player.connect(&"revived", show)
	player.connect(&"bottle_thrown", _show_bottles)
	_show_prompt(player.get(&"current_prompt"))
	var light: Node = player.get_node_or_null(^"Camera/Flashlight")
	if light:
		_show_light(light.get(&"battery").fraction(), light.call(&"is_lit"))
	_show_stamina(player.get(&"stamina").value)
	set_process(false)


## Same rect as the 3D picture (world/main.gd): uniform scale, centred.
func _fit_picture() -> void:
	var screen: Vector2 = get_viewport_rect().size
	var source := Vector2(Tuning.RENDER_WIDTH, Tuning.RENDER_HEIGHT)
	var picture: Vector2 = source * minf(screen.x / source.x, screen.y / source.y)
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	# Size first: with grow direction BOTH, resizing after positioning shifts the rect by half the change.
	grow_horizontal = Control.GROW_DIRECTION_END
	grow_vertical = Control.GROW_DIRECTION_END
	size = picture.floor()
	position = ((screen - picture) * 0.5).floor()


func show_reply(flat: int, words: String, child := false) -> void:
	_speaking_flat = flat
	var label := Strings.t(&"flat_child_reply" if child else &"flat_reply")
	_reply.text = (label % flat) + "  —  " + words
	_reply.show()


func clear_reply(flat: int) -> void:
	if _speaking_flat == flat:
		_reply.hide()


func _show_objective(key: StringName) -> void:
	_objective_key = key
	_objective.text = Strings.t(key) if key != &"" else ""
	# Brief flash so a new goal is noticed.
	_objective.modulate = Color(1.6, 1.6, 1.2)
	create_tween().tween_property(_objective, "modulate", Color.WHITE, 1.2)


func _show_prompt(key: StringName) -> void:
	_prompt_key = key
	_prompt.text = "" if key == &"" else "[E] " + Strings.t(key)
	_dot.color = DOT_IDLE if key == &"" else DOT_ACTIVE


func _show_stamina(value: float) -> void:
	_stamina_bar.value = value
	# No signal arrives once stamina is full, so fade with a tween rather than per call.
	var shown: bool = value < 1.0
	if shown != _stamina_shown:
		_stamina_shown = shown
		if _stamina_tween:
			_stamina_tween.kill()
		_stamina_tween = create_tween()
		_stamina_tween.tween_property(_stamina_box, "modulate:a", 1.0 if shown else 0.0, 0.15 if shown else 0.8)
	var tired: bool = _player != null and _player.get(&"stamina").exhausted
	_stamina_bar.modulate = Color(1, 0.55, 0.5) if tired else Color.WHITE


func _show_light(fraction: float, lit: bool) -> void:
	_light_bar.value = fraction
	var low: bool = fraction < Tuning.FLASHLIGHT_FLICKER_FRACTION
	_light_fill.bg_color = LOW_LIGHT if low else (LIGHT_ON if lit else LIGHT_OFF)


## Throw hint with the count, only while there is a bottle to throw.
func _show_bottles() -> void:
	var count: int = Game.inventory.count(&"bottle")
	_bottles.visible = count > 0
	_bottles.text = "%s x%d" % [Strings.t(&"hud_bottle"), count]


func _show_lives(count: int) -> void:
	_lives.text = "%s  %d" % [Strings.t(&"hud_lives"), count]
	_lives.modulate = Color(1, 0.52, 0.4) if count == 1 else Color.WHITE


func _refresh_texts() -> void:
	_show_lives(Game.lives)
	_show_objective(_objective_key)
	_show_prompt(_prompt_key)
	_light_label.text = Strings.t(&"hud_light")
	_stamina_label.text = Strings.t(&"hud_stamina")
	_show_bottles()
