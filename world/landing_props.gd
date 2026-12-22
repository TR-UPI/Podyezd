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
const QUILT_RED := preload("res://art/models/land_quilt_red.glb")
const QUILT_DARK := preload("res://art/models/land_quilt_dark.glb")
const DOOR_STEEL := preload("res://art/models/land_door_steel.glb")
const DOOR_SEALED := preload("res://art/models/land_door_sealed.glb")
const DOOR_PATCHED := preload("res://art/models/land_door_patched.glb")
const PEEPHOLE := preload("res://art/models/land_peephole.glb")
const MAT := preload("res://art/models/land_mat.glb")
const STOOL := preload("res://art/models/land_stool.glb")
const BROOM := preload("res://art/models/land_broom.glb")
const CARTONS := preload("res://art/models/land_cartons.glb")
const SMOKING := preload("res://art/models/land_smoking.glb")
const SHOVEL := preload("res://art/models/land_shovel.glb")
const TRIM_VESTIBULE := preload("res://art/models/land_trim_vestibule.glb")
const BOILER := preload("res://art/models/land_boiler.glb")
const MAINS := preload("res://art/models/land_mains.glb")
const STALL := preload("res://art/models/land_stall.glb")
const SHELVES := preload("res://art/models/land_shelves.glb")
const BEDFRAME := preload("res://art/models/land_bedframe.glb")
const RUBBLE := preload("res://art/models/land_rubble.glb")
const METERS := preload("res://art/models/land_meters.glb")
const METERS_OPEN := preload("res://art/models/land_meters_open.glb")
const SERVICE_SIGN := preload("res://art/models/land_service_sign.glb")
const SPALL := preload("res://art/models/land_spall.glb")
const FLAKES := preload("res://art/models/land_flakes.glb")
const CHIPS := preload("res://art/models/land_chips.glb")
const PRAM := preload("res://art/models/land_pram.glb")
const LAIR := preload("res://art/models/land_lair.glb")
const SCRAWLS := {
	"Graffiti1": preload("res://art/models/land_scrawl_stairs.glb"),
	"Graffiti2": preload("res://art/models/land_scrawl_second.glb"),
	"Graffiti3": preload("res://art/models/land_scrawl_third.glb"),
	"Graffiti4": preload("res://art/models/land_scrawl_fourth.glb"),
}
const SOUTH := 3.892
const NORTH := 0.008

func install(hall: Node3D, material: ShaderMaterial) -> void:
	for i in 5:
		var landing := hall.get_node("Floor%d" % (i + 1)) as Node3D
		var trim: PackedScene = TRIM
		if i < 2:
			trim = TRIM_ENTRY if i == 0 else TRIM_PASSAGE
		_place(landing, trim, Vector3.ZERO, 0.0, material)
		(landing.get_node("FloorPanel") as Node3D).hide()
		_place(landing, METERS_OPEN if i in [2, 4] else METERS, Vector3(4.0, 0.0, 3.1), -PI / 2, material)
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
	_place(hall, TRIM_VESTIBULE, Vector3.ZERO, 0.0, material)
	_scrawls(hall.get_node("../../Dressing"), material)
	_decay(hall, material)
	_doors(hall, material)
	_half_landings(hall, material)
	_cellar(hall.get_node("Basement"), material)

# Broken concrete under the flights that are seen from below, and paint peeling off the ceilings.
func _decay(hall: Node3D, material: ShaderMaterial) -> void:
	var slope := atan(0.5)
	for spot: Array in [[Vector3(1.02, 2.112, -1.32), -slope], [Vector3(0.95, 7.735, -2.08), -slope], [Vector3(-1.05, 3.51, -1.47), slope]]:
		_place(hall, SPALL, spot[0], 0.0, material).rotation.x = spot[1]
	for spot: Vector3 in [Vector3(-1.9, 0, 2.7), Vector3(1.9, 3, 1.1), Vector3(-1.4, 6, 1.2), Vector3(2.4, 9, 2.6), Vector3(-0.6, 12, 2.9)]:
		_place(hall, FLAKES, spot + Vector3.UP * 2.82, spot.y, material)
		_place(hall, CHIPS, spot + Vector3.UP * 0.002, spot.y, material)
	var plate := _place(hall.get_node("Service"), SERVICE_SIGN, Vector3(-6.1, 2.42, 0.004), 0.0, material)
	var text := Label3D.new()
	text.text = "МУСОРОКАМЕРА"
	text.font_size = 40
	text.pixel_size = 0.0019
	text.outline_size = 0
	text.modulate = Color("a39c84")
	text.shaded = true
	text.position.z = 0.0145
	plate.add_child(text)

# The labels were typeset, which no wall writing is. The strokes take over their places.
func _scrawls(dressing: Node3D, material: ShaderMaterial) -> void:
	for label: String in SCRAWLS:
		var typed := dressing.get_node(label) as Node3D
		typed.hide()
		var scrawl := _place(dressing, SCRAWLS[label], Vector3.ZERO, 0.0, material)
		scrawl.transform = typed.transform

# Panel0 faces +X and the south pair faces -Z. The number plates stay on top.
# The fittings in floor_typical.tscn are mirrored, so the overlays keep their lock side at -X.
func _doors(hall: Node3D, material: ShaderMaterial) -> void:
	var special := {"Floor1/Panel2": DOOR_PATCHED, "Floor3/Panel2": DOOR_STEEL,
		"Floor4/Panel0": DOOR_STEEL, "Floor5/Panel2": DOOR_SEALED}
	for i in 5:
		var landing := hall.get_node("Floor%d" % (i + 1)) as Node3D
		for j in 3:
			var path := "Floor%d/Panel%d" % [i + 1, j]
			var panel := hall.get_node(path) as Node3D
			var yaw := PI / 2 if j == 0 else PI
			var facing := Vector3.RIGHT if j == 0 else Vector3.FORWARD
			_place(panel, PEEPHOLE, facing * 0.062 + Vector3.UP * 0.43, yaw, material)
			if special.has(path):
				_place(panel, special[path], Vector3.ZERO, yaw, material)
				if special[path] == DOOR_STEEL:
					(panel.get_node("Padding" if j == 0 else "Fittings") as Node3D).hide()
			elif j < 2:
				_place(panel, QUILT_DARK if j == 0 else QUILT_RED, Vector3.ZERO, yaw, material)
		for mat: String in ["Doormat0", "Doormat1"]:
			var old := landing.get_node(mat) as Node3D
			for part: MeshInstance3D in old.find_children("*", "MeshInstance3D", true, false):
				part.hide()
			_place(old, MAT, Vector3.ZERO, 0.0, material)

# Stairs%d carries the half-landing 1.5 m above its foot. Corners only: the sills hold items.
func _half_landings(hall: Node3D, material: ShaderMaterial) -> void:
	_place(hall.get_node("Stairs0"), SHOVEL, Vector3(-1.985, 1.5, -4.2), PI / 2, material)
	_place(hall.get_node("Stairs1"), SMOKING, Vector3(1.992, 3.15, -4.25), -PI / 2, material)
	_place(hall.get_node("Stairs1"), STOOL, Vector3(1.965, 1.5, -4.3), -PI / 2, material)
	_place(hall.get_node("Stairs2"), CARTONS, Vector3(-1.965, 1.5, -4.2), PI / 2, material)
	_place(hall.get_node("Stairs3"), BROOM, Vector3(1.965, 1.5, -4.35), -PI / 2, material)
	_place(hall.get_node("Stairs4"), SMOKING, Vector3(-1.992, 3.15, -4.25), PI / 2, material)

func _cellar(cellar: Node3D, material: ShaderMaterial) -> void:
	# The plain blocks keep their colliders. Only their surfaces are replaced.
	for block: String in ["Boiler", "Pipe0", "Pipe2"]:
		(cellar.get_node(block) as Node3D).hide()
	_place(cellar, BOILER, Vector3(0.0, 0.0, 6.65), PI, material)
	_place(cellar, MAINS, Vector3.ZERO, 0.0, material)
	var number := 1
	for side: float in [-1.0, 1.0]:
		for z: float in [-3.9, -2.3, -0.7, 1.4]:
			var stall := _place(cellar, STALL, Vector3(side * 3.992, 0.0, z), -side * PI / 2, material)
			var label := Label3D.new()
			label.text = str(number)
			label.font_size = 44
			label.pixel_size = 0.0021
			label.outline_size = 0
			label.modulate = Color("3a332a")
			label.shaded = true
			label.position = Vector3(0.0, 1.33, 0.064)
			stall.add_child(label)
			number += 1
	_place(cellar, SHELVES, Vector3(-3.1, 0.0, -5.19), 0.0, material)
	_place(cellar, BEDFRAME, Vector3(3.1, 0.0, -5.19), 0.0, material)
	_place(cellar, LAIR, Vector3(0.0, 0.0, -5.188), 0.0, material)
	_place(cellar, PRAM, Vector3(1.38, 0.0, -4.62), 0.22, material)
	_place(cellar, RUBBLE, Vector3(-2.6, 0.0, 4.555), PI, material)

func _place(parent: Node3D, scene: PackedScene, at: Vector3, yaw: float, material: ShaderMaterial) -> Node3D:
	var prop := scene.instantiate() as Node3D
	for part: MeshInstance3D in prop.find_children("*", "MeshInstance3D", true, false):
		part.material_override = material
	parent.add_child(prop)
	prop.position = at
	prop.rotation.y = yaw
	return prop
