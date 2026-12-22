extends RefCounted
## Render-only geometry, shared by all flights. Dimensions in metres.
const IRON := Color("514b40")
const OXIDE := Color("845738")
const CREAM := Color("b6af91")
const RED := Color("ab3826")
const STEEL := 2
const TIMBER := 7
var surface := SurfaceTool.new()

func install(hall: Node3D, material: ShaderMaterial) -> void:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [-1.0, 1.0]:
		_rail(side)
		for i in 10:
			_nosing(side, i)
	var flight := _finish(material)
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_radiator()
	var heater := _finish(material)
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_grille()
	var grille := _finish(material)
	for i in 5:
		var stairs := hall.get_node("Stairs%d" % i) as Node3D
		_place(stairs, flight, "WallRailsAndTreads")
		# The casement already includes both risers. Replace the old single-pipe unit.
		var old := hall.get_node("Floor%d/Radiator" % (i+1)) as Node3D
		old.hide()
		_place(stairs, heater, "CastIronRadiator")
		if i < 2:
			_place(stairs, grille, "WindowGrille")

func _finish(material: ShaderMaterial) -> ArrayMesh:
	surface.generate_normals()
	surface.index()
	surface.set_material(material)
	return surface.commit()

func _place(parent: Node3D, mesh: ArrayMesh, label: String) -> void:
	var part := MeshInstance3D.new()
	part.name = label
	part.mesh = mesh
	parent.add_child(part)

func _paint(tint: Color, finish: int = 0) -> void:
	surface.set_color(tint.srgb_to_linear())
	surface.set_uv(Vector2(finish, 0.0))
	surface.set_smooth_group(-1)

func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	surface.add_vertex(a)
	surface.add_vertex(b)
	surface.add_vertex(c)
	surface.add_vertex(a)
	surface.add_vertex(c)
	surface.add_vertex(d)

# Revolve a profile around a unit axis. Each row is (distance, radius).
func _turn(at: Vector3, axis: Vector3, rows: Array[Vector2], tint: Color, sides: int = 8, finish: int = STEEL) -> void:
	_paint(tint, finish)
	var u := axis.cross(Vector3.UP if absf(axis.y) < 0.95 else Vector3.RIGHT).normalized()
	var v := axis.cross(u)
	for i in sides:
		var a := TAU*i/sides
		var b := TAU*(i+1)/sides
		var r := u*cos(a) + v*sin(a)
		var s := u*cos(b) + v*sin(b)
		for j in rows.size()-1:
			var lo := rows[j]
			var hi := rows[j+1]
			var p := at + axis*lo.x
			var q := at + axis*hi.x
			_quad(p+r*lo.y, q+r*hi.y, q+s*hi.y, p+s*lo.y)
		for end: int in [0, -1]:
			var center := at + axis*rows[end].x
			surface.add_vertex(center)
			surface.add_vertex(center + (r if end == 0 else s)*rows[end].y)
			surface.add_vertex(center + (s if end == 0 else r)*rows[end].y)

func _rod(a: Vector3, b: Vector3, radius: float, tint: Color, sides: int = 6) -> void:
	_turn(a, a.direction_to(b), [Vector2(0,radius), Vector2(a.distance_to(b),radius)], tint, sides)

func _rail(side: float) -> void:
	var wall := Vector3.RIGHT*side
	var low := Vector3(side*1.865, 0.94, -0.09)
	if side > 0.0:
		low += Vector3(0,1.5,-2.82)
	var run := Vector3(0,1.41,side*2.82)
	var axis := run.normalized()
	var length := run.length()
	_turn(low, axis, [Vector2(-0.05,0.019), Vector2(-0.032,0.038), Vector2(0,0.043),
			Vector2(length,0.043), Vector2(length+0.032,0.038), Vector2(length+0.05,0.019)],
			Color("74472e"), 10, TIMBER)
	for t: float in [0.045,0.5,0.955]:
		var grip := low + run*t
		var foot := grip - Vector3.UP*0.105
		_turn(foot, wall, [Vector2(0.095,0.043), Vector2(0.11,0.068), Vector2(0.14,0.068)], IRON)
		_rod(foot+wall*0.12, foot, 0.018, OXIDE)
		_rod(foot-Vector3.UP*0.01, grip, 0.017, IRON)
		_rod(grip-axis*0.024, grip+axis*0.024, 0.047, IRON, 10)
		for y: float in [-0.044,0.044]:
			var screw := foot + Vector3.UP*y
			_rod(screw+wall*0.091, screw+wall*0.118, 0.011, OXIDE)

# A chipped bevel projects from the cast concrete. Keep the corner in shadow.
func _nosing(side: float, i: int) -> void:
	var front := Vector3.FORWARD*side
	var start := Vector3(side*1.999, 0.12+0.15*i, 0.3*i*side)
	if side > 0.0:
		start += Vector3(0,1.5,-3.0)
	var colors: Array[Color] = [Color("acaa9b"), Color("c1bca7"), Color("938e81"), Color("453d34")]
	var cuts: Array[float] = [0.0,0.16,0.58,1.2,1.73,1.919]
	var chip := 0.24+fmod(0.437*i+(0.37 if side > 0.0 else 0.0),1.36)
	for x: float in [chip-0.046,chip,chip+0.05]:
		cuts.append(x)
	cuts.sort()
	var last := PackedVector3Array()
	for x: float in cuts:
		var edge := start - Vector3.RIGHT*side*x
		var wear := maxf(0.0,1.0-absf(x-chip)*23.0)
		var row := PackedVector3Array([
			edge-front*0.016+Vector3.UP*0.002,
			edge+front*(0.022-0.021*wear)+Vector3.UP*(0.002-0.012*wear),
			edge+front*(0.033-0.03*wear)-Vector3.UP*(0.012+0.017*wear),
			edge+front*(0.032-0.027*wear)-Vector3.UP*0.041,
			edge-Vector3.UP*0.053])
		if not last.is_empty():
			var shade := 0.52 if x < 0.17 or x > 1.8 else 0.1
			if x >= chip and x <= chip+0.051:
				shade = 0.41
			for j in 4:
				_paint(colors[j].darkened(shade))
				_quad(last[j], row[j], row[j+1], last[j+1])
		last = row

func _radiator() -> void:
	var base := Vector3(0,1.5,-5.055)
	# Cast sections flare out at each header. Leave a gap down the middle.
	for i in 12:
		var fin := base + Vector3.RIGHT*((i-5.5)*0.096)
		for offset: float in [-0.055,0.055]:
			_turn(fin+Vector3.BACK*offset, Vector3.UP, [
				Vector2(0.086,0.022), Vector2(0.108,0.041), Vector2(0.171,0.041),
				Vector2(0.205,0.029), Vector2(0.41,0.029), Vector2(0.45,0.041),
				Vector2(0.514,0.041), Vector2(0.537,0.024)],
				CREAM.darkened(0.28 if offset < 0.0 else 0.035*(i%3)), 6, 0)
		for y: float in [0.14,0.475]:
			_turn(fin+Vector3.UP*y, Vector3.BACK, [Vector2(-0.064,0.041),Vector2(0.064,0.041)], CREAM, 6, 0)
	for y: float in [0.14,0.475]:
		var hub := base + Vector3.UP*y
		_rod(hub-Vector3.RIGHT*0.58, hub+Vector3.RIGHT*0.58, 0.043, CREAM)
		for side: float in [-1.0,1.0]:
			_turn(hub, Vector3.RIGHT*side, [Vector2(0.56,0.056), Vector2(0.601,0.056),
					Vector2(0.615,0.043), Vector2(0.662,0.043)], OXIDE, 6)
	# The service wheel faces into the landing, below the sill.
	var tap := base + Vector3(-0.805,0.475,0)
	_turn(tap, Vector3.BACK, [Vector2(-0.05,0.044),Vector2(0.044,0.057),
			Vector2(0.075,0.028),Vector2(0.13,0.018)], Color("a27d48"), 6)
	var center := tap + Vector3.BACK*0.129
	for i in 12:
		var a := Vector3.RIGHT.rotated(Vector3.BACK,TAU*i/12.0)
		var b := Vector3.RIGHT.rotated(Vector3.BACK,TAU*(i+1)/12.0)
		_rod(center+a*0.094-b*0.008, center+b*0.094-a*0.008, 0.013, RED)
		if i%3 == 0:
			_rod(center,center+a*0.087,0.009,RED)
	_rod(center-Vector3.BACK*0.018,center+Vector3.BACK*0.02,0.021,IRON)

# Welded diamond grilles on the two windows reachable from the street.
func _grille() -> void:
	var center := Vector3(0,3.11,-4.885)
	var across := Vector3.RIGHT
	var up := Vector3.UP
	var steel := Color("5d645b")
	for side: float in [-1.0,1.0]:
		var post := center + across*1.31*side
		_rod(post-up*0.915, post+up*0.98, 0.024, steel, 4)
		for y: float in [-0.73,0.83]:
			var shoe := post + up*y
			_rod(shoe, shoe+Vector3.FORWARD*0.18, 0.024, IRON, 4)
			_rod(shoe+Vector3.FORWARD*0.13, shoe+Vector3.FORWARD*0.16, 0.055, OXIDE)
	for y: float in [-0.805,0.412,0.902]:
		var row := center + up*y
		_rod(row-across*1.31, row+across*1.31, 0.021, steel, 4)
	for i in range(-4,5):
		var bar := center + across*0.262*i
		_rod(bar-up*0.81, bar+up*0.91, 0.016, steel, 4)
		if i%2 != 0:
			continue
		var joint := bar - up*0.205
		for side: float in [-1.0,1.0]:
			var corner := joint+across*0.262*side
			_rod(joint-up*0.425, corner, 0.014, steel, 4)
			_rod(joint+up*0.425, corner, 0.014, steel, 4)
			var band := joint+up*0.425*side
			_rod(band-up*0.034, band+up*0.034, 0.027, OXIDE, 4)
