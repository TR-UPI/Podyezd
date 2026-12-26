extends StaticBody3D
## Each landing has different households. Alternate who answers, without
## repeating a conversation until that household's deck has been exhausted.
const KNOCK := preload("res://audio/residents/knock.wav")
const HOMES := {
	1: "couple", 2: "family", 3: "sisters", 4: "brothers",
	5: "grandchild", 6: "couple", 7: "family",
	9: "sisters", 10: "brothers", 11: "family",
	13: "couple", 14: "grandchild", 15: "sisters",
	17: "family", 18: "brothers", 19: "couple", 20: "grandchild"
}
const TALKS := {
	"couple": [["vera0"], ["anna2", "ivan5"], ["vera1"], ["anna3"],
		["ivan5", "anna5"], ["ivan2", "ivan3"], ["ivan4"], ["ivan4", "anna4"]],
	"family": [["kid0", "mum2"], ["kid1", "mum1"], ["kid2", "mum4"], ["kid3", "mum1"],
		["mum0"], ["mum5", "kid5"], ["mum3"], ["mum1", "kid0", "mum2"]],
	"sisters": [["zina0"], ["zina2"], ["zina4"], ["zina3"],
		["anna1"], ["anna4", "zina1"], ["anna3"], ["anna0", "zina5", "zina0"]],
	"brothers": [["ivan4"], ["ivan2"], ["ivan3", "ivan2"], ["ivan5", "pavel5"],
		["pavel0"], ["pavel2"], ["pavel4"], ["pavel1", "pavel3"]],
	"grandchild": [["kid1", "anna5"], ["kid4", "anna3"], ["kid3", "anna0"], ["kid5", "anna4"],
		["anna0"], ["anna4"], ["anna2", "kid4"], ["anna3"]]
}

var flat: int
var decks: Array = [[], []]
var side: int
var last: Array[int] = [-1, -1]
var busy := false
var voice := AudioStreamPlayer3D.new()
var knock := AudioStreamPlayer3D.new()
var rng := RandomNumberGenerator.new()
var conversation: Array = []
var listener: Node3D
var timer := 0.0
var line_index := 0

static func install(plate: Node3D, number: int, width: float) -> void:
	var door := new()
	door.name = "KnockDoor"
	door.flat = number
	door.position = Vector3(0, -0.56, 0.018)
	door.collision_layer = 8
	door.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(width, 2.04, 0.032)
	shape.shape = box
	door.add_child(shape)
	plate.add_child(door)

func _ready() -> void:
	add_to_group(&"interactable")
	add_to_group(&"knock_door")
	side = flat % 2
	knock.stream = KNOCK
	knock.position.y = 0.23
	knock.volume_db = -5.0
	knock.unit_size = 1.6
	knock.max_distance = 8.0
	add_child(knock)
	voice.unit_size = 2.2
	voice.max_distance = 6.5
	voice.attenuation_filter_cutoff_hz = 2400.0
	voice.attenuation_filter_db = -12.0
	add_child(voice)
	set_physics_process(false)

func get_prompt() -> StringName:
	return &"" if busy else &"prompt_knock"

func _draw() -> Array:
	var options: Array = TALKS[HOMES[flat]]
	var deck: Array = decks[side]
	if deck.is_empty():
		deck.assign(range(options.size() >> 1))
	var slot := rng.randi_range(0, deck.size() - 1)
	if deck.size() > 1 and deck[slot] == last[side]:
		slot = (slot + 1) % deck.size()
	last[side] = deck.pop_at(slot)
	var choice := last[side] + side * (options.size() >> 1)
	side = 1 - side
	return options[choice]

func interact(player: Node3D) -> void:
	if busy:
		return
	listener = player
	busy = true
	conversation = _draw()
	line_index = 0
	timer = rng.randf_range(0.96, 1.58)
	knock.pitch_scale = rng.randf_range(0.92, 1.05)
	knock.play()
	get_node("/root/Noise").call("emit", global_position + global_basis.z * 0.48, Tuning.NOISE_KNOCK)
	set_physics_process(true)

func _physics_process(delta: float) -> void:
	if not is_instance_valid(listener) or not listener.get("is_alive") or listener.global_position.distance_to(global_position) > voice.max_distance:
		_finish()
		return
	timer -= delta
	if timer > 0.0 or voice.playing:
		return
	if line_index >= conversation.size():
		_finish()
		return
	var key: String = conversation[line_index]
	line_index += 1
	var words := Strings.t(StringName(key))
	get_tree().call_group(&"resident_subtitles", &"show_reply", flat, words, key.begins_with("kid"))
	var path := "res://audio/residents/%s.ogg" % key
	if ResourceLoader.exists(path):
		voice.stream = load(path)
		voice.position = Vector3(rng.randf_range(-0.28, 0.28), 0.04 if key.begins_with("kid") else 0.42, -0.57)
		voice.pitch_scale = 1.0 + ((flat * 7) % 9 - 4) * 0.009
		voice.volume_db = -3.0 if line_index == 1 else -4.5
		voice.play()
		timer = voice.stream.get_length() / voice.pitch_scale + rng.randf_range(0.11, 0.32)
	else:
		timer = clampf(words.length() * 0.075, 1.65, 3.7)

func _finish() -> void:
	get_tree().call_group(&"resident_subtitles", &"clear_reply", flat)
	voice.stop()
	busy = false
	set_physics_process(false)
