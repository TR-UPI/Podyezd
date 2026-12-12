extends RefCounted
## Visual fittings only. Keep the item scripts, hinges and interaction shapes intact.
const STEEL := preload("res://world/mat_steel.tres")
const PAINT := preload("res://world/mat_enamel.tres")
const WOOD := preload("res://world/mat_door.tres")
const ENTRY := preload("res://world/mat_entry.tres")
const CABINET := preload("res://world/mat_wardrobe.tres")
const FUSE_TRIM := preload("res://art/models/well_fuse.glb")
const FLOOR_SIGN := preload("res://art/models/well_sign.glb")
const FLAT_TRIM := preload("res://art/models/well_flat.glb")
var dark := StandardMaterial3D.new()
var brass := StandardMaterial3D.new()
var paper := StandardMaterial3D.new()
var reflector := StandardMaterial3D.new()

func dress(interior: Node3D, slots: Node3D) -> void:
	dark.albedo_color = Color("1c2120")
	brass.albedo_color = Color("b5945d")
	brass.metallic = 0.45
	reflector.albedo_color = brass.albedo_color
	reflector.metallic = 0.35
	reflector.emission_enabled = true
	reflector.emission = Color("bf9359")
	reflector.emission_energy_multiplier = 0.072
	paper.albedo_color = Color("c7bb94")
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
		if interior.has_node("EastDoor%d" % i):
			var panel := interior.get_node("EastDoor%d" % i) as Node3D
			var anchor := Node3D.new()
			panel.add_child(anchor)
			anchor.rotation.y = -PI/2
			anchor.position = Vector3(-0.116,0.54,0)
			_plate(anchor,i*4+4)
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
			&"ExitDoor", &"FlatDoor", &"Door8", &"Door16":
				mesh.material_override = ENTRY if slot.name == &"ExitDoor" else WOOD
				var width := (mesh.mesh as BoxMesh).size.x
				if slot.name != &"ExitDoor":
					_threshold(mesh, width, slot.name == &"Door16")
				if slot.has_meta("number"):
					for side: float in [-1.0,1.0]:
						_box(slot,Vector3(side*0.745,1.1,-0.08),Vector3(0.11,2.2,0.26),CABINET)
					_box(slot,Vector3(0,2.15,-0.08),Vector3(1.38,0.1,0.26),CABINET)
					var anchor := Node3D.new()
					mesh.add_child(anchor)
					anchor.position = Vector3(0,0.54,0.039)
					_plate(anchor, int(slot.get_meta("number")))
				if slot.name == &"FlatDoor":
					slot.add_child(FLAT_TRIM.instantiate())
					for side: float in [-1.0, 1.0]:
						_box(slot,Vector3(side*0.65,1.12,-0.05),Vector3(0.30,2.24,0.25),CABINET)
					_box(slot,Vector3(0,2.17,-0.05),Vector3(1.0,0.14,0.25),CABINET)
				for side: float in [-1.0,1.0]:
					_handle(mesh,Vector3(width*0.5-0.13,-0.06,side*0.065),true)
			&"ServiceDoor":
				mesh.material_override = STEEL
				for side: float in [-1.0,1.0]:
					_box(slot, Vector3(side*0.79,1.05,-0.17), Vector3(0.10,2.1,0.23), STEEL)
					_handle(mesh,Vector3(0.58,-0.06,side*0.065),true)
					for i in 6:
						_box(mesh,Vector3(0,-0.8+i*0.045,side*0.035),Vector3(0.76,0.024,0.025),dark)
			&"ServiceLocker", &"ClosetFlat", &"ClosetCellar", &"Closet8":
				mesh.material_override = STEEL if slot.name == &"ServiceLocker" else CABINET
				for side: float in [-1.0,1.0]:
					_box(mesh,Vector3(0.075*side,-0.09,0.475),Vector3(0.022,0.19,0.04),reflector)
			&"Intercom":
				mesh.material_override = STEEL
				_box(mesh,Vector3(0,0.148,0.087),Vector3(0.24,0.091,0.018),dark)
				for i in 12:
					_box(mesh,Vector3((i%3-1)*0.072,0.034-floorf(i/3.0)*0.063,0.096),Vector3(0.052,0.039,0.028),PAINT)
	for i in 10:
		var box := interior.get_node("Mailbox%d" % i) as Node3D
		_box(box,Vector3(-0.056,-0.036,0.099),Vector3(0.133,0.057,0.01),paper)
		_number(box,Vector3(-0.056,-0.036,0.106),i+1,0.00092,dark.albedo_color)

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
	_box(parent,at,Vector3(0.062,0.184,0.036),reflector if usable else brass)
	_box(parent,at+Vector3(-0.057,0.03,0),Vector3(0.182,0.032,0.066),reflector if usable else STEEL)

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

# Replace only the original 20 cm pickup cubes. Leave the interaction bodies in place.
func _pickup(mesh: MeshInstance3D, kind: StringName) -> void:
	var tint := mesh.material_override as StandardMaterial3D
	if not tint:
		return
	var prop := Node3D.new()
	mesh.get_parent().add_child(prop)
	match kind:
		&"panel_key":
			prop.rotation.y = 0.48
			var glint := brass.duplicate() as StandardMaterial3D
			glint.emission_enabled = true
			glint.emission = Color("ffc46c")
			glint.emission_energy_multiplier = 0.16
			_box(prop, Vector3(0.04,0.015,0), Vector3(0.17,0.023,0.024), glint)
			for s: float in [-1.0,1.0]:
				_box(prop,Vector3(-0.075,0.015,s*0.043),Vector3(0.10,0.023,0.021),tint)
				_box(prop,Vector3(-0.075+s*0.04,0.015,0),Vector3(0.02,0.023,0.077),tint)
				_box(prop,Vector3(0.09+s*0.022,0.015,0.025),Vector3(0.021,0.023,0.045),brass)
		&"battery":
			for s: float in [-1.0,1.0]:
				_round(prop, s*0.04,0.07,0.035,0.14,tint)
				_round(prop, s*0.04,0.123,0.036,0.031,dark)
				_round(prop, s*0.04,0.145,0.015,0.011,brass)
		&"fuse":
			_round(prop,0,0.086,0.052,0.172,paper)
			_round(prop,0,0.086,0.053,0.04,tint)
			for y: float in [0.019,0.155]:
				_round(prop,0,y,0.056,0.038,brass)
		&"bottle":
			_round(prop,0,0.1,0.067,0.2,tint)
			_round(prop,0,0.11,0.068,0.091,paper)
			_round(prop,0,0.21,0.049,0.04,tint)
			_round(prop,0,0.26,0.026,0.08,tint)
			_round(prop,0,0.30,0.029,0.02,dark)
		_:
			prop.queue_free()
			return
	mesh.hide()

func _round(parent: Node3D, x: float, y: float, radius: float, height: float, mat: Material) -> void:
	var body := CylinderMesh.new()
	body.top_radius = radius
	body.bottom_radius = radius
	body.radial_segments = 10
	body.height = height
	body.material = mat
	var part := MeshInstance3D.new()
	part.mesh = body
	part.position = Vector3(x,y,0)
	parent.add_child(part)
