@tool
extends EditorScenePostImport
## Post-import for art/models/dvor17.glb.
## Tames Blender light units, dims emissive windows, drops hidden geometry,
## adds trimesh collisions to small props.

# Node-name prefixes. Godot turns "." into "_" in node names.
const DROP_PREFIXES: Array[String] = ["Уличный фасад"]
const COLLIDE_PREFIXES: Array[String] = [
	"Седан", "Контейнеры", "Скамья", "Секции ограды", "Горка", "Карусель",
	"Качели", "Песочница", "Ракета", "Фонарь", "Тополь",
]
# Omni light name prefix -> [energy, range, shadow]. Longest prefixes first.
const OMNI: Array = [
	["Натриевый свет", 0.6, 14.0, false],
	["Гаражи", 0.25, 6.0, false],
	["Плафон 17", 1.2, 7.0, true],
	["Плафон", 0.35, 5.0, false],
	["Подъезд 17", 0.6, 5.0, false],
]
# Material name -> emission energy multiplier.
const EMISSION: Dictionary = {"warm": 0.6, "tv": 0.6, "bulb": 2.0}
const DIR_ENERGY := 0.04


func _post_import(scene: Node) -> Object:
	var to_drop: Array[Node] = []
	for n: Node in scene.find_children("*", "", true, false):
		var node_name := String(n.name)
		if _has_prefix(node_name, DROP_PREFIXES):
			to_drop.append(n)
		elif n is DirectionalLight3D:
			var d := n as DirectionalLight3D
			d.light_energy = DIR_ENERGY
			d.shadow_enabled = false
		elif n is OmniLight3D:
			_setup_omni(n as OmniLight3D, node_name)
		elif n is MeshInstance3D:
			_setup_mesh(n as MeshInstance3D, scene, _has_prefix(node_name, COLLIDE_PREFIXES))
	for n: Node in to_drop:
		n.get_parent().remove_child(n)
		n.free()
	return scene


func _setup_omni(l: OmniLight3D, node_name: String) -> void:
	for row: Array in OMNI:
		if node_name.begins_with(row[0]):
			l.light_energy = row[1]
			l.omni_range = row[2]
			l.shadow_enabled = row[3]
			return
	l.light_energy = 0.5
	l.omni_range = 5.0
	push_warning("yard_import: unknown light " + node_name)


func _setup_mesh(mi: MeshInstance3D, scene: Node, collide: bool) -> void:
	var mesh := mi.mesh
	if mesh == null:
		return
	for i in mesh.get_surface_count():
		var mat := mesh.surface_get_material(i) as StandardMaterial3D
		if mat == null:
			continue
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		if EMISSION.has(mat.resource_name):
			mat.emission_energy_multiplier = EMISSION[mat.resource_name]
	if collide:
		mi.create_trimesh_collision()
		for c: Node in mi.get_children():
			if c is StaticBody3D:
				c.collision_layer = 1
				c.collision_mask = 0
				c.owner = scene  # without owner the body is not saved into the imported scene
				for s: Node in c.get_children():
					s.owner = scene


func _has_prefix(s: String, prefixes: Array[String]) -> bool:
	for p in prefixes:
		if s.begins_with(p):
			return true
	return false
