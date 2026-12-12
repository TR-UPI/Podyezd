extends Node3D

@onready var monster: Node3D = $"../Monster"
var actor: Node3D

func bind_actor(player: Node3D) -> void:
	actor = player
	if actor.has_signal("footstep"):
		actor.connect("footstep", _footstep)
	monster.connect("step", func(at: Vector3) -> void: play_at("step", at, 15.0))
	monster.connect("chase_started", func() -> void: play_at("chase", monster.global_position, 18.0))
	var noise := get_node_or_null("/root/Noise")
	if noise:
		noise.connect("noise_emitted", _noise)

func _noise(at: Vector3, radius: float) -> void:
	if is_equal_approx(radius, 14.0):
		play_at("glass", at, radius)

func _footstep(surface: StringName) -> void:
	var sound := String(surface) if surface in [&"tile", &"metal"] else "concrete"
	if actor.global_position.y < -2.7:
		sound = "metal"
	play_at(sound, actor.global_position, 6.0, -13.0)

func start_interior() -> void:
	var room := AudioStreamPlayer.new()
	room.stream = load("res://audio/room.wav")
	room.volume_db = -12.0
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

func play_at(sound: String, at: Vector3, distance: float, volume: float = -4.0) -> void:
	var voice := AudioStreamPlayer3D.new()
	voice.stream = load("res://audio/%s.wav" % sound)
	voice.max_distance = distance
	voice.unit_size = 3.0
	voice.volume_db = volume
	voice.pitch_scale = randf_range(0.94,1.06)
	add_child(voice)
	voice.global_position = at
	voice.finished.connect(voice.queue_free)
	voice.play()
