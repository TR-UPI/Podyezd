extends RefCounted
## Render-only trim and belongings. Solid shapes stay within 0.35 m of a wall, inside the
## clearance of both capsules, so the baked navigation and the hit tests are unaffected.
const TRIM := preload("res://art/models/land_trim.glb")
const TRIM_ENTRY := preload("res://art/models/land_trim_entry.glb")
const TRIM_PASSAGE := preload("res://art/models/land_trim_passage.glb")
const HYDRANT := preload("res://art/models/land_hydrant.glb")
const LEAFLETS := preload("res://art/models/land_leaflets.glb")
const SLED := preload("res://art/models/land_sled.glb")
const VALENKI := preload("res://art/models/land_valenki.glb")
const CABINET := preload("res://art/models/land_cabinet.glb")
const TUB := preload("res://art/models/land_tub.glb")
const CHEST := preload("res://art/models/land_chest.glb")
const LEAK := preload("res://art/models/land_leak.glb")
const PLANKS := preload("res://art/models/land_planks.glb")
const LINO := preload("res://art/models/land_lino.glb")
const SOUTH := 3.892
const NORTH := 0.008

func install(hall: Node3D, material: ShaderMaterial) -> void:
	for i in 5:
		var landing := hall.get_node("Floor%d" % (i + 1)) as Node3D
		var trim: PackedScene = TRIM
		if i < 2:
			trim = TRIM_ENTRY if i == 0 else TRIM_PASSAGE
		_place(landing, trim, Vector3.ZERO, 0.0, material)
	_place(hall.get_node("Floor1"), HYDRANT, Vector3(1.32, 0.86, SOUTH), PI, material)
	_place(hall.get_node("Floor1"), LEAFLETS, Vector3(3.05, 0.0, 0.036), 0.0, material)
	_place(hall.get_node("Floor2"), SLED, Vector3(-3.0, 0.92, NORTH), 0.0, material)
	_place(hall.get_node("Floor2"), VALENKI, Vector3(1.72, 0.0, SOUTH - 0.03), PI, material)
	_place(hall.get_node("Floor3"), CABINET, Vector3(-1.2, 0.0, SOUTH - 0.03), PI, material)
	_place(hall.get_node("Floor4"), TUB, Vector3(-0.98, 1.08, SOUTH), PI, material)
	_place(hall.get_node("Floor4"), CHEST, Vector3(-0.98, 0.0, SOUTH - 0.03), PI, material)
	_place(hall.get_node("Floor5"), LEAK, Vector3(0.72, 0.0, 3.71), 0.0, material)
	_place(hall.get_node("Floor5"), PLANKS, Vector3(-1.2, 0.0, SOUTH - 0.03), PI, material)
	_place(hall.get_node("Floor5"), LINO, Vector3(3.66, 0.0, SOUTH - 0.03), PI, material)

func _place(parent: Node3D, scene: PackedScene, at: Vector3, yaw: float, material: ShaderMaterial) -> void:
	var prop := scene.instantiate() as Node3D
	for part: MeshInstance3D in prop.find_children("*", "MeshInstance3D", true, false):
		part.material_override = material
	parent.add_child(prop)
	prop.position = at
	prop.rotation.y = yaw
