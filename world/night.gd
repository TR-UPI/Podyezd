extends Node
## Cosmetic effects only. No collision, AI noise or changes to the baked level.
const DRIFT := preload("res://world/drift.gdshader")
var snow: ShaderMaterial
var dust: ShaderMaterial
var clock := 0.0
var indoors := false
var neighbour: MeshInstance3D
var player: Node3D
var covers: Dictionary[OmniLight3D, StandardMaterial3D] = {}

func _ready() -> void:
	var level := get_parent() as Node3D
	var hall := level.get_node("NavigationRegion3D/Interior") as Node3D
	var yard := level.get_node("Yard") as Node3D
	yard.get_node("Entrance").connect(&"entered", _inside)
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	for i in 3:
		var lamp := hall.get_node(["PowerLamp", "Flicker1", "Flicker2"][i]) as OmniLight3D
		var glass := StandardMaterial3D.new()
		glass.albedo_color = Color("82796c")
		glass.emission_enabled = true
		glass.emission = Color("ffcd78")
		glass.emission_energy_multiplier = 0.0
		_glow_bulb(hall.get_node("Floor%d/BulbLamp" % (i+1)), glass)
		covers[lamp] = glass
	# One neighbour is awake. Keep the glow below the door and away from the stairs.
	_door_gap(hall.get_node("Floor2/Panel2"))
	neighbour = _door_gap(hall.get_node("Floor4/Panel1"))
	snow = _drift_material(Vector3(43.0, 9.5, 28.3), true)
	snow.set_shader_parameter("porch", yard.get_node("Entrance/EntryShape").global_position + Vector3.UP)
	_cloud(yard, Vector3(0,4.75,0), snow, 6400)
	dust = _drift_material(Vector3(2.7, 2.1, 1.9), false)
	for i in 5:
		_cloud(hall.get_node("Floor%d" % (i + 1)), Vector3(0, -0.24, -4.0), dust, 58)
	_cloud(hall.get_node("Flat12"), Vector3(9.8, 1.65, -2.15), dust, 82)
	_cloud(hall.get_node("Basement"), Vector3(-2.48, 1.5, 6.8), dust, 47)

func _inside() -> void:
	indoors = true
	player = get_tree().get_first_node_in_group(&"player") as Node3D

func _process(delta: float) -> void:
	clock += delta
	var material := dust if indoors else snow
	material.set_shader_parameter("clock", clock)
	if indoors:
		for lamp: OmniLight3D in covers:
			covers[lamp].emission_energy_multiplier = minf(1.55, lamp.light_energy * 2.0)

		# Only one neighbour reacts. Darkness stays until the next run.
		if neighbour and is_instance_valid(player) and player.global_position.distance_to(neighbour.global_position) < 3.15:
			var fade := create_tween()
			fade.tween_interval(0.46)
			fade.tween_property(neighbour.get_node("Spill"), "light_energy", 0.0, 0.19)
			fade.parallel().tween_property(neighbour, "transparency", 1.0, 0.19)
			fade.tween_callback(neighbour.hide)
			neighbour = null

# The bare bulb replaced the old LightCover box: light only its glass surface.
func _glow_bulb(lamp: Node3D, glass: StandardMaterial3D) -> void:
	for part: MeshInstance3D in lamp.find_children("*", "MeshInstance3D", true, false):
		for surface in part.mesh.get_surface_count():
			if part.mesh.surface_get_material(surface).resource_name == "khr_glass":
				part.set_surface_override_material(surface, glass)

func _door_gap(panel: Node3D) -> MeshInstance3D:
	var gap := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(1.09, 0.017, 0.014)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color("efab50")
	mesh.material = glow
	gap.mesh = mesh
	gap.position = Vector3(0, -1.04, -0.05)
	gap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	panel.add_child(gap)
	var leak := OmniLight3D.new()
	leak.name = "Spill"
	leak.light_color = glow.albedo_color
	leak.light_energy = 0.07
	leak.omni_range = 1.45
	leak.position = Vector3(0, 0.09, -0.16)
	gap.add_child(leak)
	return gap

func _drift_material(extent: Vector3, outside: bool) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = DRIFT
	material.set_shader_parameter("extent", extent)
	material.set_shader_parameter("snow", outside)
	return material

func _cloud(parent: Node3D, centre: Vector3, material: ShaderMaterial, count: int) -> void:
	var cloud := MultiMeshInstance3D.new()
	var mesh := MultiMesh.new()
	mesh.transform_format = MultiMesh.TRANSFORM_3D
	mesh.use_custom_data = true
	mesh.mesh = QuadMesh.new()
	mesh.instance_count = count
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for i in count:
		mesh.set_instance_transform(i, Transform3D.IDENTITY)
		mesh.set_instance_custom_data(i, Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
	var size: Vector3 = material.get_shader_parameter("extent")
	mesh.custom_aabb = AABB(-size * 0.5, size)
	cloud.multimesh = mesh
	cloud.material_override = material
	cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cloud.position = centre
	parent.add_child(cloud)
