extends StaticBody3D
## Hide spot (I4). The player stands inside, just behind the doors, and looks out through a slit.
## Interact again to leave (Interactor -> player.leave_hiding()). Front = local +Z, origin on the floor.

const SIZE: Vector3 = Vector3(1.1, 2.1, 0.9)  # matches the Mesh/Shape box in hide_closet.tscn
const INSET: float = 0.03       # inner panels sit this far inside the outer box
const PANEL: float = 0.02       # panel thickness
const SLIT: float = 0.025       # gap between the two door leaves
const STAND_Z: float = 0.12     # player's feet, local Z (towards the doors, keeps the kill distance short)
const WOOD: Color = Color(0.16, 0.1, 0.06)

var _inside: Node3D
var _leaves: Array[Node3D] = []
var _opening: Tween


func _ready() -> void:
	_inside = _build_inside()
	_inside.visible = false
	add_child(_inside)


func get_prompt() -> StringName:
	return &"prompt_hide"


func interact(player: Node) -> void:
	player.call("hide_in", self)


## Player transform while hidden: inside, facing out through the doors (player forward is -Z).
func get_hide_transform() -> Transform3D:
	return global_transform * Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, 0.0, STAND_Z))


## Shows the inner walls only while someone is inside; from outside they would just z-fight.
func set_occupied(occupied: bool) -> void:
	if _opening:
		_opening.kill()
	for leaf in _leaves:
		leaf.rotation.y = 0.0
	_inside.visible = occupied
	$Mesh.visible = not occupied


func inspection_point() -> Vector3:
	return to_global(Vector3(0, 0, 1.02))


func inspect() -> void:
	_opening = create_tween().set_parallel().set_trans(Tween.TRANS_QUAD)
	for leaf in _leaves:
		_opening.tween_property(leaf, "rotation:y", signf(leaf.position.x) * 1.3, 0.55)


## The outer box is back-face culled, so from inside it is invisible: add thin inner panels.
func _build_inside() -> Node3D:
	var root := Node3D.new()
	root.name = &"Inside"
	var material := StandardMaterial3D.new()
	material.albedo_color = WOOD
	var inner := SIZE - Vector3.ONE * INSET * 2.0
	var mid_y: float = SIZE.y * 0.5
	var back_z: float = -inner.z * 0.5
	var front_z: float = inner.z * 0.5
	var side_x: float = inner.x * 0.5
	_panel(root, material, Vector3(inner.x, inner.y, PANEL), Vector3(0.0, mid_y, back_z))
	_panel(root, material, Vector3(PANEL, inner.y, inner.z), Vector3(-side_x, mid_y, 0.0))
	_panel(root, material, Vector3(PANEL, inner.y, inner.z), Vector3(side_x, mid_y, 0.0))
	_panel(root, material, Vector3(inner.x, PANEL, inner.z), Vector3(0.0, SIZE.y - INSET, 0.0))
	var leaf: float = (inner.x - SLIT) * 0.5
	for side: float in [-1.0, 1.0]:
		var hinge := Node3D.new()
		hinge.position = Vector3(side * side_x, mid_y, front_z)
		root.add_child(hinge)
		_leaves.append(hinge)
		_panel(hinge, material, Vector3(leaf, inner.y, PANEL), Vector3(-side * leaf * 0.5, 0, 0))
	return root


func _panel(parent: Node3D, material: Material, size: Vector3, at: Vector3) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	parent.add_child(instance)
