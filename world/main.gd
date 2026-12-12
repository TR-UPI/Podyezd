extends Node

@export var psx_enabled := true
const PLAYER := "res://player/player.tscn"
const HUD := "res://ui/hud.tscn"
const PREVIEW := preload("res://world/yard_preview.gd")

@onready var viewport: SubViewport = $World/SubViewport
@onready var spawn: Marker3D = $World/SubViewport/Level/Yard/PlayerSpawn


func _ready() -> void:
	get_viewport().size_changed.connect(_fit_world)
	_fit_world()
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
	$World/SubViewport/Audio.bind_actor(actor)
	if not actor is PREVIEW:
		if ResourceLoader.exists(HUD):
			$HUD.add_child((load(HUD) as PackedScene).instantiate())
		for panel: String in ["death_screen", "win_screen", "keypad", "pause"]:
			var path := "res://ui/%s.tscn" % panel
			if ResourceLoader.exists(path):
				$Overlays.add_child((load(path) as PackedScene).instantiate())

func _fit_world() -> void:
	var screen := get_viewport().get_visible_rect().size
	var ratio := minf(screen.x / 320.0, screen.y / 240.0)
	$World.scale = Vector2.ONE * ratio
	$World.position = (screen - Vector2(320, 240) * ratio) * 0.5
