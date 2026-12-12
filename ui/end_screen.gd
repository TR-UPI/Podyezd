extends CanvasLayer
## Death and win screens (U2). Instanced hidden under Overlays (main.tscn); waits for its Game signal,
## covers the level in black, shows the caption, then returns to the menu (AGENTS.md §5).
## The root is a CanvasLayer so it can draw above the death scare's own fade (layer 100).

enum Outcome { DEATH, WIN }

const LAYER: int = 110
const CAPTION_FADE: float = 0.6

@export var outcome: Outcome = Outcome.DEATH

@onready var _black: ColorRect = %Black
@onready var _caption: Label = %Caption


func _ready() -> void:
	layer = LAYER
	visible = false
	if outcome == Outcome.DEATH:
		Game.player_died.connect(play)
	else:
		Game.player_escaped.connect(play)
	Strings.language_changed.connect(_refresh_text)
	_refresh_text()


## Runs the screen once: fade to black, caption, hold, menu.
func play() -> void:
	if visible:
		return
	visible = true
	Game.input_locked = true
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	# After death the scare has already faded to black; after the win the door opens first.
	var fade: float = 0.0 if outcome == Outcome.DEATH else Tuning.WIN_FADE_TIME
	var hold: float = Tuning.DEATH_SCREEN_TIME if outcome == Outcome.DEATH else Tuning.WIN_SCREEN_TIME
	_black.modulate.a = 0.0 if fade > 0.0 else 1.0
	_caption.modulate.a = 0.0
	var tween := create_tween()
	if fade > 0.0:
		tween.tween_property(_black, "modulate:a", 1.0, fade)
	tween.tween_property(_caption, "modulate:a", 1.0, CAPTION_FADE)
	tween.tween_interval(hold - CAPTION_FADE)
	tween.tween_callback(Game.go_to_menu)


func _refresh_text() -> void:
	_caption.text = Strings.t(&"screen_death" if outcome == Outcome.DEATH else &"screen_win")
