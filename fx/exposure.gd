extends Node
## Per-run exposure. Never modify a shared environment or the AI's light inputs.
const SETTINGS_SCRIPT: Script = preload("res://core/settings.gd")
var actor: Node3D
var post: ShaderMaterial
var room: Environment
var lamp: OmniLight3D
var ambient: float
var far_limit: float
var adaptation := 0.0
var indoors := false

func _ready() -> void:
	# The menu backdrop is instanced under its own SubViewport.
	var container := get_viewport().get_parent() as SubViewportContainer
	if container and container.material is ShaderMaterial:
		container.material = container.material.duplicate()
		post = container.material
		process_mode = Node.PROCESS_MODE_ALWAYS

func bind(player: Node3D, level: Node3D, material: ShaderMaterial) -> void:
	actor = player
	post = material
	room = level.get("interior_environment").duplicate()
	level.set("interior_environment", room)
	ambient = room.ambient_light_energy
	far_limit = room.fog_depth_end
	lamp = level.get_node("NavigationRegion3D/Interior/PowerLamp")
	level.get_node("Yard/Entrance").connect("entered", func() -> void: indoors = true)
	process_mode = Node.PROCESS_MODE_ALWAYS

func _process(delta: float) -> void:
	if not post:
		return
	var value: Variant = SETTINGS_SCRIPT.get("brightness")
	post.set_shader_parameter("brightness", clampf(float(value), 0.5, 1.5) if value != null else 1.0)
	if not indoors or get_tree().paused or not is_instance_valid(actor):
		return
	# Local fallback while the player-side P6 implementation is pending.
	if "dark_adaptation" in actor:
		adaptation = clampf(float(actor.get("dark_adaptation")), 0.0, 1.0)
	else:
		var lit := "flashlight_on" in actor and bool(actor.get("flashlight_on"))
		var under_lamp := lamp.light_energy > 0.0 and absf(actor.global_position.y) < 0.75 \
			and actor.global_position.distance_to(lamp.global_position) < 3.6
		var target := 0.0 if lit else (0.3 if under_lamp else 1.0)
		adaptation = move_toward(adaptation, target, delta / (30.0 if target > adaptation else 1.0))
	room.ambient_light_energy = ambient * (1.0 + 0.62 * adaptation)
	room.fog_depth_end = far_limit + 1.6 * adaptation
	post.set_shader_parameter("adaptation", adaptation)
