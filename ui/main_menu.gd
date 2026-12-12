extends Control
## Main menu (U3). Backdrop: the friend's stairwell (world/menu_backdrop.tscn) rendered at 320x240
## like the level, with the Tenant standing a little closer after every death (AGENTS.md §1).

const BACKDROP: String = "res://world/menu_backdrop.tscn"
const MONSTER: String = "res://monster/monster.tscn"
const SPOTS: int = 4  # MenuSpot0..3, far to near
const MARGIN: float = 40.0  # title and buttons, from the left edge of the picture

@onready var _world: SubViewportContainer = %World
@onready var _viewport: SubViewport = %Viewport
@onready var _title: Label = %Title
@onready var _buttons: Control = %Buttons
@onready var _play: Button = %Play
@onready var _settings_button: Button = %SettingsButton
@onready var _quit: Button = %Quit
@onready var _settings: Control = %Settings
@onready var _calibration: Control = %Calibration


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_build_backdrop()
	get_viewport().size_changed.connect(_fit_world)
	_fit_world()
	_play.pressed.connect(Game.start_run)
	_settings_button.pressed.connect(_open_settings)
	_quit.pressed.connect(get_tree().quit)
	_settings.connect(&"closed", _on_settings_closed)
	_calibration.connect(&"closed", _on_calibration_closed)
	Strings.language_changed.connect(_refresh_texts)
	_refresh_texts()
	_play.grab_focus()
	if not Settings.calibrated:  # U4: first launch asks for brightness before anything else
		_buttons.hide()
		_calibration.call(&"open")


## Index of the MenuSpot the Tenant stands on: one step closer per death, at most the last.
static func spot_for(deaths: int) -> int:
	return mini(deaths, SPOTS - 1)


func _build_backdrop() -> void:
	if not ResourceLoader.exists(BACKDROP):
		return  # black background until W6 exists
	var backdrop: Node3D = (load(BACKDROP) as PackedScene).instantiate()
	_viewport.add_child(backdrop)
	if not ResourceLoader.exists(MONSTER):
		return
	var spot := backdrop.get_node_or_null("MenuSpot%d" % spot_for(Game.deaths)) as Node3D
	if spot == null:
		return
	var monster: Node3D = (load(MONSTER) as PackedScene).instantiate()
	monster.set(&"ai_enabled", false)
	monster.name = &"Monster"
	_viewport.add_child(monster)
	monster.global_transform = spot.global_transform


## Same fit as the level (world/main.gd): uniform scale, centred, letterboxed.
func _fit_world() -> void:
	var screen: Vector2 = get_viewport_rect().size
	var source := Vector2(Tuning.RENDER_WIDTH, Tuning.RENDER_HEIGHT)
	var ratio: float = minf(screen.x / source.x, screen.y / source.y)
	_world.scale = Vector2.ONE * ratio
	_world.position = (screen - source * ratio) * 0.5
	# Keep the title and buttons on the picture, not on the black bars beside it.
	_title.position.x = _world.position.x + MARGIN
	_buttons.position.x = _world.position.x + MARGIN


func _open_settings() -> void:
	_buttons.hide()
	_settings.call(&"open")


func _on_settings_closed() -> void:
	_buttons.show()
	_settings_button.grab_focus()


func _on_calibration_closed() -> void:
	_buttons.show()
	_play.grab_focus()


func _refresh_texts() -> void:
	_title.text = Strings.t(&"game_title")
	_play.text = Strings.t(&"menu_play")
	_settings_button.text = Strings.t(&"menu_settings")
	_quit.text = Strings.t(&"menu_quit")
