extends Node

@export var psx_enabled := true
const PLAYER := "res://player/player.tscn"
const HUD := "res://ui/hud.tscn"
const PREVIEW := preload("res://world/yard_preview.gd")
var console_option: Button

@onready var viewport: SubViewport = $World/SubViewport
@onready var spawn: Marker3D = $World/SubViewport/Level/Yard/PlayerSpawn


func _ready() -> void:
	get_viewport().size_changed.connect(_fit_world)
	_fit_world()
	$World.material = $World.material.duplicate()
	($World.material as ShaderMaterial).set_shader_parameter("enabled", psx_enabled)
	var actor: CharacterBody3D
	if ResourceLoader.exists(PLAYER):
		actor = (load(PLAYER) as PackedScene).instantiate() as CharacterBody3D
	else:
		actor = PREVIEW.new()
		actor.call("build_preview", $HUD)
	actor.name = "Player"
	actor.transform = spawn.global_transform
	viewport.add_child(actor)
	var eyes := preload("res://fx/exposure.gd").new()
	eyes.name = "Exposure"
	add_child(eyes)
	eyes.bind(actor, viewport.get_node("Level"), $World.material)
	$World/SubViewport/Audio.bind_actor(actor)
	var game := get_node("/root/Game")
	game.connect(&"player_escaped", _finish_run)
	if actor.has_signal(&"died"):
		actor.connect(&"died", _finish_run)
		actor.connect(&"revived", _resume_run)
		actor.connect(&"entering_cover", viewport.get_node("Monster").observe_cover)
	else:
		game.connect(&"player_died", _finish_run)
	if not actor is PREVIEW:
		if ResourceLoader.exists(HUD):
			$HUD.add_child((load(HUD) as PackedScene).instantiate())
		for panel: String in ["death_screen", "win_screen", "keypad", "pause"]:
			var path := "res://ui/%s.tscn" % panel
			if ResourceLoader.exists(path):
				$Overlays.add_child((load(path) as PackedScene).instantiate())

	if get_tree().current_scene == self and not actor is PREVIEW:
		_choose_difficulty()

const SPEED_FACTORS := [0.55, 1.0, 1.25]
const LIVES := [3, 3, 1]
const OPTIONS := {
	"ru": ["Лёгкая", "Средняя", "Сложная"],
	"en": ["Easy", "Medium", "Hard"]
}

func _choose_difficulty() -> void:
	get_node("/root/Game").set("input_locked", true)
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	$HUD.hide()
	var shade := ColorRect.new()
	shade.name = "Difficulty"
	shade.process_mode = Node.PROCESS_MODE_ALWAYS
	shade.color = Color(0.005, 0.01, 0.02, 0.68)
	shade.theme = preload("res://ui/pixel_theme.tres")
	$Overlays.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var centre := CenterContainer.new()
	shade.add_child(centre)
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = 430
	column.add_theme_constant_override("separation", 15)
	centre.add_child(column)
	var language: String = get_node("/root/Strings").get("language")
	var title := Label.new()
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.text = Strings.t(&"run_setup")
	title.add_theme_font_size_override("font_size", 26)
	title.custom_minimum_size.y = 58
	column.add_child(title)
	console_option = Button.new()
	console_option.name = "EnableConsole"
	console_option.toggle_mode = true
	console_option.toggled.connect(_show_console_option)
	_show_console_option(false)
	console_option.custom_minimum_size.y = 44
	column.add_child(console_option)
	var heading := Label.new()
	heading.text = Strings.t(&"run_level")
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.modulate = Color("dec798")
	column.add_child(heading)
	for i in SPEED_FACTORS.size():
		var button := Button.new()
		button.name = ["Easy", "Medium", "Hard"][i]
		button.text = "%s   %s ×%d" % [OPTIONS[language][i], Strings.t(&"hud_lives"), LIVES[i]]
		button.custom_minimum_size.y = 54
		column.add_child(button)
		button.pressed.connect(_start_at.bind(i))
		if i == 1:
			button.grab_focus()
	var back := Button.new()
	back.text = "В меню" if language == "ru" else "Main menu"
	column.add_child(back)
	back.pressed.connect(Callable(get_node("/root/Game"), "go_to_menu"))

func _show_console_option(enabled: bool) -> void:
	var state := Strings.t(&"dev_on" if enabled else &"dev_off")
	console_option.text = "%s (F1)   %s" % [Strings.t(&"dev_option"), state]
	console_option.modulate = Color("a6e8bb") if enabled else Color.WHITE

func _start_at(index: int) -> void:
	var panel := $Overlays.get_node_or_null("Difficulty")
	if not panel or panel.is_queued_for_deletion():
		return
	var brain: RefCounted = viewport.get_node("Monster").get("brain")
	var rules: Dictionary = brain.get("rules").duplicate()
	for key: String in ["MONSTER_PATROL_SPEED", "MONSTER_INVESTIGATE_SPEED", "MONSTER_CHASE_SPEED"]:
		rules[key] = float(rules[key]) * SPEED_FACTORS[index]
	brain.set("rules", rules)
	Game.lives = LIVES[index]
	if console_option.button_pressed:
		var console := preload("res://ui/dev_console.gd").new()
		console.name = "DevConsole"
		console.actor = viewport.get_node("Player")
		console.tenant = viewport.get_node("Monster")
		$Overlays.add_child(console)
	panel.queue_free()
	$HUD.show()
	get_node("/root/Game").set("input_locked", false)
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

# The end screens fade in while the level is still running. Prevent a second
# outcome and stop the keypad from accepting input underneath either fade.
func _finish_run() -> void:
	var tenant := viewport.get_node("Monster") as CharacterBody3D
	tenant.set("ai_enabled", false)
	tenant.velocity = Vector3.ZERO
	for panel: Node in $Overlays.get_children():
		if panel.is_in_group(&"keypad"):
			panel.set_process_input(false)
			panel.process_mode = Node.PROCESS_MODE_DISABLED
			panel.hide()

func _resume_run() -> void:
	viewport.get_node("Monster").return_home()
	for panel: Node in $Overlays.get_children():
		if panel.is_in_group(&"keypad"):
			panel.process_mode = Node.PROCESS_MODE_INHERIT
			panel.set_process_input(true)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _fit_world() -> void:
	var screen := get_viewport().get_visible_rect().size
	var ratio := minf(screen.x / 320.0, screen.y / 240.0)
	$World.scale = Vector2.ONE * ratio
	$World.position = (screen - Vector2(320, 240) * ratio) * 0.5
