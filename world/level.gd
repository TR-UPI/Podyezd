extends Node3D

const Finishes := preload("res://world/fixtures.gd")
const FLICKER := preload("res://fx/flicker_light.gd")
@onready var interior: Node3D = $NavigationRegion3D/Interior
@export var interior_environment: Environment
@export var randomize_key := true
var finishes := Finishes.new()


func _enter_tree() -> void:
	var map := get_world_3d().navigation_map
	NavigationServer3D.map_set_cell_size(map, 0.1)
	NavigationServer3D.map_set_cell_height(map, 0.05)


func _ready() -> void:
	# Binary scene export strips .tscn connections to nodes inside non-editable sub-scenes (Yard/Entrance).
	if not $Yard/Entrance.is_connected(&"entered", _on_entered):
		$Yard/Entrance.connect(&"entered", _on_entered)
	for lamp: OmniLight3D in $Yard/Model.find_children("Натриевый свет*", "OmniLight3D", true, false):
		if absf(lamp.position.x + 11.64) < 0.1:
			lamp.add_child(FLICKER.new())
			break
	for lamp: String in ["Flicker1", "Flicker2"]:
		interior.get_node(lamp).add_child(FLICKER.new())
	var game := get_node_or_null("/root/Game")
	if game:
		game.connect("power_changed", _power)
		_power(game.get("power_on"))
	# Set the first apartment back behind the service vestibule.
	for part: String in ["West", "WestPaint", "FrameDoor0", "Panel0", "Knob0", "Doormat0"]:
		var node := interior.get_node("Floor1/" + part) as Node3D
		node.position.x -= 4.0
	# The second floor alone has a back door (Items/Door8Back) in the return wall.
	for part: String in ["ReturnR", "ReturnRPaint"]:
		var wall := interior.get_node("Floor2/" + part) as CSGBox3D
		wall.position.x = 2.22
		wall.size.x = 0.44 if part == "ReturnR" else 0.45
	if randomize_key:
		var spots: Array[Node3D] = []
		for marker: Node3D in interior.find_children("*", "Marker3D", true, false):
			if marker.is_in_group(&"key_spot"):
				spots.append(marker)
		if not spots.is_empty():
			$Items/PanelKey.global_position = spots.pick_random().global_position
	_place_items()
	finishes.dress(interior, $Items)

func _power(on: bool) -> void:
	interior.get_node("PowerLamp").light_energy = 1.0 if on else 0.0
	interior.get_node("IntercomLight").light_energy = 0.105 if on else 0.0
	finishes.power(on)

func _place_items() -> void:
	# Items are siblings of the baked geometry. Their interaction layers never enter the bake.
	for slot: Marker3D in $Items.get_children():
		var path := "res://items/%s.tscn" % slot.get_meta("scene")
		if not ResourceLoader.exists(path):
			continue
		var instance := (load(path) as PackedScene).instantiate() as Node3D
		if slot.has_meta("number") or slot.has_meta("width"):
			instance.set("width", slot.get_meta("width", 1.38))
		if slot.has_meta("item"):
			instance.set("item_id", StringName(slot.get_meta("item")))
		if slot.name == &"ExitDoor":
			instance.set("is_exit", true)
			interior.get_node("ClosedDoor").hide()
			interior.get_node("Handle").hide()
		if slot.name == &"Intercom":
			interior.get_node("IntercomCase").hide()
		slot.add_child(instance)

func _on_entered() -> void:
	$Environment.environment = interior_environment
	var monster := get_node_or_null("../Monster") as Node3D
	if monster:
		monster.show()
		monster.set("ai_enabled", true)
	# Wake the tenant before reporting the entry noise. The yard itself is disabled
	# after the transition, so use the interior hinge as the sound origin.
	var noise := get_node_or_null("/root/Noise")
	if noise:
		noise.call("emit", $DoorSlam.global_position, Tuning.NOISE_DOOR)
	var audio := get_node_or_null("../Audio")
	if audio:
		audio.call("start_interior")
		$DoorSlam.stream = preload("res://audio/shut.ogg")
		var close := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		close.tween_interval(0.52)
		close.tween_callback($DoorSlam.play)
	else:
		$DoorSlam.play()
