extends RefCounted
## Visual fittings only. Keep the item scripts, hinges and interaction shapes intact.
const StairTrim := preload("res://world/stair_trim.gd")
const LandingProps := preload("res://world/landing_props.gd")
const RoomProps := preload("res://world/room_props.gd")
const KnockDoor := preload("res://items/knock_door.gd")
const STEEL := preload("res://world/mat_steel.tres")
const PAINT := preload("res://world/mat_enamel.tres")
const WOOD := preload("res://world/mat_door.tres")
const ENTRY := preload("res://world/mat_entry.tres")
const CABINET := preload("res://world/mat_wardrobe.tres")
const FUSE_TRIM := preload("res://art/models/well_fuse.glb")
const FLOOR_SIGN := preload("res://art/models/well_sign.glb")
const STREET_DOOR := preload("res://art/models/land_street_door.glb")
const SERVICE_DOOR := preload("res://art/models/land_service_door.glb")
const FLAT_TRIM := preload("res://art/models/well_flat.glb")
const DETAILS := preload("res://world/detail.gdshader")
const VENEER := preload("res://art/textures/entry_wood.png")
const HANDLE := preload("res://art/models/detail_handle.glb")
const MAIL := preload("res://art/models/detail_mail.glb")
const INTERCOM := preload("res://art/models/detail_intercom.glb")
const LOCKER := preload("res://art/models/detail_locker.glb")
const WARDROBE := preload("res://art/models/detail_wardrobe.glb")
const PICKUPS := {
	&"panel_key": preload("res://art/models/detail_key.glb"),
	&"fuse": preload("res://art/models/detail_fuse.glb"),
	&"battery": preload("res://art/models/detail_battery.glb"),
	&"bottle": preload("res://art/models/detail_bottle.glb")
}
var dark := StandardMaterial3D.new()
var brass := StandardMaterial3D.new()
var paper := StandardMaterial3D.new()
var aged := _paint(0.0)
var useful := _paint(0.067)
var key_paint := _paint(0.22)
var cabinet_front := _paint(0.035)
var display := _paint(0.0)

func _paint(glint: float) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = DETAILS
	material.set_shader_parameter("veneer", VENEER)
	material.set_shader_parameter("glint", glint)
	return material

func _attach(parent: Node3D, scene: PackedScene, material: ShaderMaterial) -> Node3D:
	var prop := scene.instantiate() as Node3D
	for part: MeshInstance3D in prop.find_children("*","MeshInstance3D",true,false):
		part.material_override = material
	parent.add_child(prop)
	return prop

func power(on: bool) -> void:
	display.set_shader_parameter("powered", on)

func dress(interior: Node3D, slots: Node3D) -> void:
	StairTrim.new().install(interior, aged)
	LandingProps.new().install(interior, aged)
	RoomProps.new().install(interior, aged)
	cabinet_front.set_shader_parameter("cabinet", true)
	dark.albedo_color = Color("1c2120")
	brass.albedo_color = Color("b5945d")
	brass.metallic = 0.45
	paper.albedo_color = Color("c7bb94")
	_living_room(interior.get_node("Flat12"))
	for i in 5:
		var floor_node := interior.get_node("Floor%d" % (i+1)) as Node3D
		var number := interior.get_node("Number%d" % i) as Label3D
		var plate := FLOOR_SIGN.instantiate() as Node3D
		number.add_child(plate)
		plate.position.z = -0.023
		for j in 3:
			var panel := floor_node.get_node("Panel%d" % j) as Node3D
			var anchor := Node3D.new()
			panel.add_child(anchor)
			anchor.rotation.y = PI/2 if j == 0 else PI
			anchor.position = Vector3(0.051,0.61,0) if j == 0 else Vector3(0,0.61,-0.051)
			_plate(anchor,i*4+j+1)
			KnockDoor.install(anchor, i * 4 + j + 1, 1.13)
		if interior.has_node("EastDoor%d" % i):
			var panel := interior.get_node("EastDoor%d" % i) as Node3D
			var anchor := Node3D.new()
			panel.add_child(anchor)
			anchor.rotation.y = -PI/2
			anchor.position = Vector3(-0.116,0.54,0)
			_plate(anchor,i*4+4)
			KnockDoor.install(anchor, i * 4 + 4, 1.60)
			_handle(anchor, Vector3(0.48,-0.69,0.04))
		# A painted service conduit along the south wall.
		_box(floor_node,Vector3(0,2.58,3.84),Vector3(8,0.04,0.04),STEEL)
		_box(floor_node,Vector3(1.77,1.95,3.84),Vector3(0.035,1.27,0.04),STEEL)
		_box(floor_node,Vector3(1.77,1.32,3.82),Vector3(0.105,0.15,0.08),PAINT)
	for slot: Node3D in slots.get_children():
		if not slot.get_child_count():
			continue
		var item := slot.get_child(0)
		if slot.name == &"FuseBox":
			var lid := item.get_node_or_null("Hinge/Door") as MeshInstance3D
			if lid:
				lid.set_surface_override_material(0, PAINT)
				lid.add_child(FUSE_TRIM.instantiate())
			continue
		var mesh := item.get_node_or_null("Mesh") as MeshInstance3D
		if not mesh or not mesh.mesh is BoxMesh or mesh.mesh.material:
			continue
		if slot.has_meta("item") and (mesh.mesh as BoxMesh).size.is_equal_approx(Vector3.ONE * 0.2):
			_pickup(mesh, StringName(slot.get_meta("item")))
			continue
		if mesh.material_override:
			continue
		match slot.name:
			&"ExitDoor", &"FlatDoor", &"Door8", &"Door8Back", &"Door16":
				mesh.material_override = ENTRY if slot.name == &"ExitDoor" else WOOD
				var width := (mesh.mesh as BoxMesh).size.x
				if slot.name == &"ExitDoor":
					_attach(mesh, STREET_DOOR, aged)
					# The wall behind the frame is solid. The open door shows the night instead.
					var night := StandardMaterial3D.new()
					night.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
					night.albedo_color = Color("070b12")
					_box(slot, Vector3(0, 1.05, -0.24), Vector3(1.29, 2.1, 0.006), night)
				else:
					_threshold(mesh, width, slot.name == &"Door16")
				if slot.has_meta("number"):
					for side: float in [-1.0,1.0]:
						_box(slot,Vector3(side*0.745,1.1,-0.08),Vector3(0.11,2.2,0.26),CABINET)
					_box(slot,Vector3(0,2.15,-0.08),Vector3(1.38,0.1,0.26),CABINET)
					var anchor := Node3D.new()
					mesh.add_child(anchor)
					anchor.position = Vector3(0,0.54,0.039)
					_plate(anchor, int(slot.get_meta("number")))
				if slot.name == &"Door8Back":
					for side: float in [-1.0,1.0]:
						_box(slot,Vector3(side*0.65,1.05,-0.15),Vector3(0.05,2.1,0.26),CABINET)
				if slot.name == &"FlatDoor":
					slot.add_child(FLAT_TRIM.instantiate())
					for side: float in [-1.0, 1.0]:
						_box(slot,Vector3(side*0.65,1.12,-0.05),Vector3(0.30,2.24,0.25),CABINET)
					_box(slot,Vector3(0,2.17,-0.05),Vector3(1.0,0.14,0.25),CABINET)
				for side: float in [-1.0,1.0]:
					_handle(mesh,Vector3(width*0.5-0.13,-0.06,side*0.065),true)
			&"ServiceDoor":
				mesh.material_override = STEEL
				_attach(mesh, SERVICE_DOOR, aged)
				for side: float in [-1.0,1.0]:
					_box(slot, Vector3(side*0.79,1.05,-0.17), Vector3(0.10,2.1,0.23), STEEL)
					_handle(mesh,Vector3(0.58,-0.06,side*0.065),true)
					for i in 6:
						_box(mesh,Vector3(0,-0.8+i*0.045,side*0.035),Vector3(0.76,0.024,0.025),dark)
			&"ServiceLocker", &"ClosetFlat", &"ClosetCellar", &"Closet8":
				mesh.material_override = STEEL if slot.name == &"ServiceLocker" else CABINET
				_attach(mesh, LOCKER if slot.name == &"ServiceLocker" else WARDROBE, cabinet_front)
			&"Intercom":
				var panel := _attach(item, INTERCOM, display)
				panel.transform = mesh.transform
				mesh.hide()
	for i in 10:
		var box := interior.get_node("Mailbox%d" % i) as Node3D
		interior.get_node("Lock%d" % i).hide()
		_attach(box, MAIL, aged)
		_number(box,Vector3(-0.051,-0.038,0.112),i+1,0.00099,dark.albedo_color)

func _living_room(flat: Node3D) -> void:
	var seat := flat.get_node("Armchair") as Node3D
	var cloth := preload("res://world/mat_carpet.tres")
	var oak := preload("res://world/mat_oak.tres")
	_box(seat, Vector3(0, 0.21, 0), Vector3(0.84, 0.29, 0.72), oak)
	_box(seat, Vector3(0, 0.37, -0.06), Vector3(0.69, 0.15, 0.65), cloth)
	_box(seat, Vector3(0, 0.68, 0.3), Vector3(0.85, 0.87, 0.18), cloth)
	for side: float in [-1.0, 1.0]:
		_box(seat, Vector3(side * 0.39, 0.47, -0.04), Vector3(0.12, 0.4, 0.71), cloth)
		_box(seat, Vector3(side * 0.39, 0.68, -0.04), Vector3(0.13, 0.035, 0.73), oak)
	var tv := preload("res://items/television.gd").new()
	tv.name = "TenantTV"
	flat.add_child(tv)
	tv.position = Vector3(8.54, 1.16, -0.72)
	tv.rotation.y = PI / 2
	_box(tv, Vector3(0, -0.415, 0), Vector3(1.24, 0.07, 0.67), oak)
	for side: float in [-1.0, 1.0]:
		_box(tv, Vector3(side * 0.48, -0.61, -0.255), Vector3(0.055, 0.36, 0.065), dark)
		_box(tv, Vector3(side * 0.48, -0.47, -0.03), Vector3(0.055, 0.06, 0.5), dark)
	_box(tv, Vector3.ZERO, Vector3(1.12, 0.76, 0.55), oak)
	_box(tv, Vector3(-0.1, 0, 0.302), Vector3(0.85, 0.64, 0.12), dark)
	for i in 8:
		_box(tv, Vector3(0.435, -0.26 + i * 0.025, 0.28), Vector3(0.14, 0.012, 0.02), dark)
	for y: float in [0.04, 0.21]:
		var knob := MeshInstance3D.new()
		var dial := CylinderMesh.new()
		dial.top_radius = 0.058
		dial.bottom_radius = 0.065
		dial.height = 0.06
		dial.material = brass
		knob.mesh = dial
		knob.rotation.x = PI / 2
		knob.position = Vector3(0.435, y, 0.3)
		tv.add_child(knob)
	# Player-only collision keeps the chair accessible to its owner.
	var body := StaticBody3D.new()
	body.collision_layer = 16
	body.collision_mask = 0
	seat.add_child(body)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.87, 0.98, 0.74)
	shape.shape = box
	shape.position.y = 0.49
	body.add_child(shape)

# Warm light from the occupied rooms, cold from the TV flat. Attach the
# sliver to the leaf so the light never hangs across an open doorway.
func _threshold(leaf: MeshInstance3D, width: float, cold: bool) -> void:
	var leak := StandardMaterial3D.new()
	leak.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	leak.albedo_color = Color("7996b2") if cold else Color("ba8552")
	_box(leaf, Vector3(0,-1.034,0.035), Vector3(width-0.08,0.021,0.012), leak)
	var bounce := OmniLight3D.new()
	bounce.name = "ThresholdGlow"
	bounce.omni_range = 1.72
	bounce.light_energy = 0.10
	bounce.light_color = leak.albedo_color
	bounce.position = Vector3(0,-0.91,0.21)
	leaf.add_child(bounce)

func _plate(anchor: Node3D, number: int) -> void:
	_box(anchor,Vector3.ZERO,Vector3(0.225,0.118,0.022),dark)
	_number(anchor,Vector3(0,0,0.015),number,0.0024,paper.albedo_color)
	_box(anchor,Vector3(0,-0.18,0.01),Vector3(0.035,0.035,0.024),brass)

func _handle(parent: Node3D, at: Vector3, usable := false) -> void:
	var handle := _attach(parent, HANDLE, useful if usable else aged)
	handle.position = Vector3(at.x, at.y, signf(at.z)*0.044 if usable else at.z)
	if at.z < 0:
		handle.scale.z = -1.0

func _number(parent: Node3D, at: Vector3, number: int, scale_px: float, color: Color) -> void:
	var label := Label3D.new()
	label.text = str(number)
	label.font_size = 44
	label.pixel_size = scale_px
	label.outline_size = 0
	label.modulate = color
	label.shaded = true
	label.position = at
	parent.add_child(label)

func _box(parent: Node3D, at: Vector3, extent: Vector3, material: Material) -> void:
	var box := BoxMesh.new()
	box.size = extent
	box.material = material
	var part := MeshInstance3D.new()
	part.mesh = box
	part.position = at
	parent.add_child(part)

# Preserve the pickup body's origin, ray target and deletion lifecycle.
func _pickup(mesh: MeshInstance3D, kind: StringName) -> void:
	if not PICKUPS.has(kind):
		return
	var prop := _attach(mesh.get_parent(), PICKUPS[kind], key_paint if kind == &"panel_key" else useful)
	if kind == &"panel_key":
		prop.rotation.y = 0.48
	mesh.hide()
