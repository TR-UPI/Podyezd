extends RefCounted
## Render-only trim and furniture for the open flats. Plain blocks that are replaced keep their
## colliders, everything else hangs on a wall, so navigation and hit tests are unaffected.
const TRIM_8 := preload("res://art/models/room_trim_8.glb")
const TRIM_12 := preload("res://art/models/room_trim_12.glb")
const TRIM_16 := preload("res://art/models/room_trim_16.glb")
const KITCHEN_8 := preload("res://art/models/room_kitchen_8.glb")
const KITCHEN_12 := preload("res://art/models/room_kitchen_12.glb")
const WALLSHELF := preload("res://art/models/room_wallshelf.glb")
const BED := preload("res://art/models/room_bed.glb")
const TABLE := preload("res://art/models/room_table.glb")
const RACK := preload("res://art/models/room_rack.glb")
const HALLSTAND := preload("res://art/models/room_hallstand.glb")
const WINDOW_8 := preload("res://art/models/room_window_8.glb")
const WINDOW_12 := preload("res://art/models/room_window_12.glb")
const WINDOW_16 := preload("res://art/models/room_window_16.glb")
const SIDEBOARD_8 := preload("res://art/models/room_sideboard_8.glb")
const SIDEBOARD_16 := preload("res://art/models/room_sideboard_16.glb")
const TV_STAND := preload("res://art/models/room_tvstand.glb")
const SOFA := preload("res://art/models/room_sofa.glb")
const CUPBOARDS := preload("res://art/models/room_cupboards.glb")
const STENKA := preload("res://art/models/room_stenka.glb")
const MIRROR := preload("res://art/models/room_mirror.glb")
const PORTRAIT := preload("res://art/models/room_portrait.glb")
const ABSENT := preload("res://art/models/room_absent.glb")
const GROWTH := preload("res://art/models/room_growth.glb")
const LAMPSHADE := preload("res://art/models/room_lampshade.glb")
const LAMPDISH := preload("res://art/models/room_lampdish.glb")
const CLOCK := preload("res://art/models/room_clock.glb")
const SWITCH := preload("res://art/models/room_switch.glb")
const PAPER := preload("res://world/mat_paper.tres")
const SOCKET := preload("res://art/models/room_socket.glb")

var aged: ShaderMaterial

func install(hall: Node3D, material: ShaderMaterial) -> void:
	aged = material
	_flat_8(hall.get_node("Flat8"))
	_flat_12(hall.get_node("Flat12"))
	_flat_16(hall.get_node("Flat16"))
	_place(hall.get_node("Flat8"), LAMPSHADE, Vector3(8.8, 2.815, 0.68))
	_place(hall.get_node("Flat12"), LAMPSHADE, Vector3(6.0, 2.815, 1.65), 0.7)
	_place(hall.get_node("Flat16"), LAMPSHADE, Vector3(5.31, 2.815, 0.1), 2.4)
	_place(hall.get_node("Service"), LAMPDISH, Vector3(-6.14, 2.651, 1.1))

func _flat_8(flat: Node3D) -> void:
	_replace(flat, ["Bench", "Sideboard", "SofaBase", "Backrest"])
	_place(flat, TRIM_8, Vector3.ZERO)
	_paper_entrance(flat)
	_place(flat, KITCHEN_8, Vector3(5.61, 0.0, -0.2), PI)
	_place(flat, CUPBOARDS, Vector3(5.41, 1.645, -0.2), PI)
	_place(flat, WINDOW_8, Vector3(5.62, 0.0, -3.5))
	_place(flat, SIDEBOARD_8, Vector3(8.16, 0.0, -3.45))
	_place(flat, SOFA, Vector3(11.14, 0.0, 0.08), -PI / 2)
	_place(flat, HALLSTAND, Vector3(5.75, 0.0, 0.028))
	_place(flat, SWITCH, Vector3(4.216, 1.5, 2.62), PI / 2)
	_place(flat, SOCKET, Vector3(11.2, 0.32, 1.9), -PI / 2)
	_place(flat, CLOCK, Vector3(7.7, 1.95, 3.9), PI)
	_place(flat, MIRROR, Vector3(8.33, 1.62, -3.494))
	_place(flat, GROWTH, Vector3(9.15, 0.0, 3.894), PI)

func _flat_12(flat: Node3D) -> void:
	_replace(flat, ["Counter", "Table", "cabinet"])
	_place(flat, TRIM_12, Vector3.ZERO)
	_paper_entrance(flat)
	_place(flat, KITCHEN_12, Vector3(5.51, 0.0, -3.494))
	_place(flat, WINDOW_12, Vector3(9.78, 0.0, -3.494))
	_place(flat, STENKA, Vector3(6.62, 0.0, 3.86), PI)
	_place(flat, WALLSHELF, Vector3(5.72, 1.62, -3.494))
	_place(flat, TABLE, Vector3(10.48, 0.0, -2.82))
	_place(flat, RACK, Vector3(5.35, 0.0, 0.007))
	_place(flat, SWITCH, Vector3(4.216, 1.5, 2.62), PI / 2)
	_place(flat, SOCKET, Vector3(8.256, 0.32, -1.9), PI / 2)
	_place(flat, PORTRAIT, Vector3(7.2, 1.66, -3.494))
	_place(flat, CLOCK, Vector3(8.256, 1.95, -0.7), PI / 2)

func _flat_16(flat: Node3D) -> void:
	# UnderBed takes over collision after navigation baking.
	flat.get_node("Bed").use_collision = false
	_replace(flat, ["Bed", "Mattress", "Pillow", "Sideboard", "TVStand"])
	_place(flat, TRIM_16, Vector3.ZERO)
	_paper_entrance(flat)
	_place(flat, WINDOW_16, Vector3(8.04, 0.0, -3.5))
	_place(flat, SIDEBOARD_16, Vector3(5.32, 0.0, -3.45))
	_place(flat, TV_STAND, Vector3(9.99, 0.0, -3.42))
	_place(flat, ABSENT, Vector3(5.38, 1.66, -3.494))
	# The wallpaper kept its colour under the picture.
	var fresh := PAPER.duplicate() as ShaderMaterial
	fresh.set_shader_parameter("tint", Color(0.88, 0.79, 0.64))
	_sheet(flat, Vector3(0.8, 0.56, 0.004), Vector3(5.38, 1.66, -3.496), fresh)
	_place(flat, BED, Vector3(10.58, 0.0, 2.35))
	_place(flat, SWITCH, Vector3(4.216, 1.5, 2.62), PI / 2)
	_place(flat, SOCKET, Vector3(11.2, 0.32, -1.9), -PI / 2)

# The entrance wall belongs to the landing, so its inner face carried stairwell paint.
func _paper_entrance(flat: Node3D) -> void:
	for area: Rect2 in [Rect2(0.0, 0.0, 0.71, 2.82), Rect2(2.31, 0.0, 1.59, 2.82), Rect2(0.71, 2.2, 1.6, 0.62)]:
		_sheet(flat, Vector3(0.016, area.size.y, area.size.x), Vector3(4.208, area.get_center().y, area.get_center().x), PAPER)

func _sheet(flat: Node3D, size: Vector3, at: Vector3, material: Material) -> void:
	var sheet := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	box.material = material
	sheet.mesh = box
	sheet.position = at
	flat.add_child(sheet)

func _replace(flat: Node3D, blocks: Array[String]) -> void:
	for block: String in blocks:
		(flat.get_node(block) as Node3D).hide()

func _place(parent: Node3D, scene: PackedScene, at: Vector3, yaw := 0.0) -> void:
	var prop := scene.instantiate() as Node3D
	for part: MeshInstance3D in prop.find_children("*", "MeshInstance3D", true, false):
		part.material_override = aged
	parent.add_child(prop)
	prop.position = at
	prop.rotation.y = yaw
