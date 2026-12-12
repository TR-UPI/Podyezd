extends Node3D

@onready var monster: Node3D = $"../Monster"
var actor: Node3D
var tracks: Dictionary = {}
var inside := false
var last_pos := Vector3.ZERO
var step_distance := 0.0
var previous_sample := -1
var synthetic_steps := false
var doors: Dictionary = {}
var pursuit: AudioStreamPlayer3D
var floor_mix := 0.0

func _track(id: String, gain: float) -> void:
	var stream := AudioStreamPlayer.new()
	stream.stream = load("res://audio/%s.ogg" % id)
	stream.volume_db = gain
	add_child(stream)
	tracks[id] = stream
	stream.finished.connect(stream.play)
	# The headless dummy mixer cannot drain long streams on immediate shutdown.
	if DisplayServer.get_name() != "headless" or OS.get_cmdline_user_args().has("--test-audio"):
		stream.play()

func _physics_process(delta: float) -> void:
	if not is_instance_valid(actor):
		return
	if inside:
		var depth := clampf((-actor.global_position.y - 0.4) / 2.2, 0.0, 1.0)
		floor_mix = move_toward(floor_mix, depth, delta * 0.8)
		tracks.stairwell.volume_db = -10.0 + linear_to_db(maxf(0.001,1.0-floor_mix))
		tracks.underground.volume_db = -12.0 + linear_to_db(maxf(0.001,floor_mix))
	if synthetic_steps:
		var movement := actor.global_position - last_pos
		last_pos = actor.global_position
		movement.y = 0.0
		if movement.length() < 0.5:
			step_distance += movement.length()
		if step_distance > 0.76:
			step_distance = 0.0
			_footstep(&"concrete")

func bind_actor(player: Node3D) -> void:
	actor = player
	_track("outside", -9.0)
	last_pos = actor.global_position
	synthetic_steps = not actor.has_signal("footstep")
	var game := get_node_or_null("/root/Game")
	if game:
		game.connect("item_picked", _pickup)
		game.connect("player_escaped", _exit)
	if actor.has_signal("footstep"):
		actor.connect("footstep", _footstep)
	monster.connect("step", func(at: Vector3) -> void: play_at("step", at, 15.0))
	monster.connect("chase_started", _pursue)
	var noise := get_node_or_null("/root/Noise")
	if noise:
		noise.connect("noise_emitted", _noise)

func _pickup(item: StringName) -> void:
	if item == &"panel_key":
		play_at("keys", actor.global_position, 5.0, -5.0)

func _exit() -> void:
	play_at("unlock", Vector3(0,1,3.55), 8.0, -2.0)

func _pursue() -> void:
	if not is_instance_valid(pursuit):
		pursuit = play_at("pursuit", monster.global_position, 18.0, -8.0)
		pursuit.reparent(monster, true)

func _noise(at: Vector3, radius: float) -> void:
	if is_equal_approx(radius, 10.0):
		# Sprint shares the door radius. Only door anchors may toggle a latch.
		if actor.global_position.distance_to(at) < 0.12:
			return
		for door: String in ["ExitDoor", "FlatDoor"]:
			var slot := get_node("../Level/Items/" + door) as Node3D
			if slot.global_position.distance_to(at) < 0.75:
				doors[door] = not doors.get(door, false)
				play_at("open" if doors[door] else "shut", at, 10.0)
				break
	elif is_equal_approx(radius, 14.0):
		play_at("glass", at, radius)

func _footstep(surface: StringName) -> void:
	if not inside:
		var local := actor.global_position - Vector3(0, 0, 100)
		var snow := absf(local.x) < 14.0 and absf(local.z) < 8.5
		previous_sample = (previous_sample + randi_range(1,2)) % 3
		play_at(("snow" if snow else "road") + str(previous_sample), actor.global_position, 6.0, -6.0)
		return
	var sound := String(surface) if surface in [&"tile", &"metal"] else "concrete"
	if actor.global_position.y < -2.7:
		sound = "metal"
	play_at(sound, actor.global_position, 6.0, -13.0)

func start_interior() -> void:
	inside = true
	tracks.outside.stop()
	_track("stairwell", -10.0)
	_track("underground", -72.0)
	play_at("locked", Vector3(0,1,3.55), 7.0, -8.0)
	var room := AudioStreamPlayer.new()
	room.stream = load("res://audio/room.wav")
	room.volume_db = -19.0
	add_child(room)
	room.finished.connect(room.play)
	room.play()
	var breath := AudioStreamPlayer3D.new()
	breath.stream = load("res://audio/breath.wav")
	breath.position.y = 1.7
	breath.max_distance = 5.0
	monster.add_child(breath)
	breath.finished.connect(breath.play)
	breath.play()

func play_at(sound: String, at: Vector3, distance: float, volume: float = -4.0) -> AudioStreamPlayer3D:
	var voice := AudioStreamPlayer3D.new()
	var path := "res://audio/%s.ogg" % sound
	voice.stream = load(path if ResourceLoader.exists(path) else "res://audio/%s.wav" % sound)
	voice.max_distance = distance
	voice.unit_size = 3.0
	voice.volume_db = volume
	voice.pitch_scale = randf_range(0.94,1.06)
	add_child(voice)
	voice.global_position = at
	voice.finished.connect(voice.queue_free)
	voice.play()
	return voice

func _exit_tree() -> void:
	for track: AudioStreamPlayer in tracks.values():
		if is_instance_valid(track):
			track.stop()
			track.stream = null
	tracks.clear()
