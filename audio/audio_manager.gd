extends Node3D

const BED_DB := {"outside": -17.0, "stairwell": -18.0, "underground": -20.0, "room": -25.0}
const TRIM_DB := -6.0
const STEP_COUNT := 6
const FLAT := AABB(Vector3(4.1, 5.8, -3.5), Vector3(7.1, 2.95, 7.4))

@onready var monster: Node3D = $"../Monster"
var actor: Node3D
var tracks: Dictionary[String, AudioStreamPlayer] = {}
var inside := false
var last_pos := Vector3.ZERO
var step_distance := 0.0
var synthetic_steps := false
var doors: Dictionary[Node3D, bool] = {}
var door_voices: Dictionary[Node3D, AudioStreamPlayer3D] = {}
var pursuit: AudioStreamPlayer3D
var chase_delay := 0.0
var breath_delay := 4.0
var breathing: AudioStreamPlayer3D
var finished_run := false
var zone := ""
var remaining := 0.0
var quiet := 0.0
var decks: Dictionary = {}
var previous: Dictionary = {}
var rng := RandomNumberGenerator.new()

# Use a separate shuffle bag for every surface and bed, including the refill boundary.
func _draw(key: String, count: int) -> int:
	var bag: Array = decks.get(key, [])
	if bag.is_empty():
		bag = range(count)
		decks[key] = bag
	var index := rng.randi_range(0, bag.size()-1)
	if bag.size() > 1 and previous.get(key, -1) == bag[index]:
		index = (index + 1) % bag.size()
	var result: int = bag.pop_at(index)
	previous[key] = result
	return result

func _location() -> String:
	if not inside:
		return "outside"
	var at := actor.global_position
	if FLAT.has_point(at):
		return "room"
	# Hysteresis around the half-landing prevents chatter on the basement stairs.
	if at.y < (-1.25 if zone == "underground" else -1.65):
		return "underground"
	return "stairwell"

func _cue(id: String) -> void:
	zone = id
	quiet = 0.0
	var bed := tracks[id]
	bed.stop()
	bed.volume_db = -72.0
	bed.pitch_scale = rng.randf_range(0.96, 1.03)
	var duration := bed.stream.get_length()
	var section := _draw(id, 3)
	var start := (section + rng.randf_range(0.0, 0.32)) * duration / 3.0
	var span := rng.randf_range(4.0, 6.0) if id == "room" else rng.randf_range(15.0, 24.0)
	remaining = minf(span, (duration - start) / bed.pitch_scale)
	if DisplayServer.get_name() != "headless" or OS.get_cmdline_user_args().has("--test-audio"):
		bed.play(start)

func _ambience(delta: float) -> void:
	var next := _location()
	if next != zone:
		_cue(next)
	elif quiet > 0.0:
		quiet -= delta
		if quiet <= 0.0:
			_cue(zone)
	else:
		remaining -= delta
		if remaining <= 0.0:
			tracks[zone].stop()
			quiet = rng.randf_range(25.0, 48.0) if zone == "room" else rng.randf_range(7.0, 17.0)
	for id: String in tracks:
		var bed := tracks[id]
		if not bed.playing:
			continue
		var target := 0.0
		if id == zone:
			target = db_to_linear(BED_DB[id]) * clampf(remaining / 1.5, 0.0, 1.0)
		var gain := move_toward(bed.volume_linear, target, db_to_linear(BED_DB[id]) * delta)
		if gain <= 0.00001 and id != zone:
			bed.stop()
		else:
			bed.volume_linear = maxf(gain, 0.00001)

func _physics_process(delta: float) -> void:
	if not is_instance_valid(actor):
		return
	_ambience(delta)
	if inside:
		_check_doors()
		if finished_run:
			return
		chase_delay = maxf(0.0, chase_delay - delta)
		breath_delay -= delta
		if breath_delay <= 0.0 and monster.global_position.distance_to(actor.global_position) < 5.0 and not _quiet_approach():
			breathing = play_at("breath", monster.global_position + Vector3.UP * 1.7, 5.0, -8.0)
			breathing.reparent(monster, true)
			breath_delay = rng.randf_range(8.0, 16.0)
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
	for id: String in BED_DB:
		var bed := AudioStreamPlayer.new()
		bed.stream = load("res://audio/" + id + (".wav" if id == "room" else ".ogg"))
		add_child(bed)
		tracks[id] = bed
	_cue("outside")
	last_pos = actor.global_position
	synthetic_steps = not actor.has_signal("footstep")
	var game := get_node_or_null("/root/Game")
	if game:
		game.connect("item_picked", _pickup)
		game.connect("player_escaped", _exit)
		game.connect("player_died", _silence_tenant)
	if actor.has_signal(&"died"):
		actor.connect(&"died", _silence_tenant)
	if actor.has_signal("footstep"):
		actor.connect("footstep", _footstep)
	for slot: String in ["ExitDoor", "FlatDoor"]:
		var marker := get_node_or_null("../Level/Items/" + slot)
		if marker and marker.get_child_count() > 0:
			var door := marker.get_child(0) as Node3D
			if door and "is_open" in door:
				doors[door] = door.get("is_open")
	monster.connect("step", _monster_step)
	monster.connect("chase_started", _pursue)
	var noise := get_node_or_null("/root/Noise")
	if noise:
		noise.connect("noise_emitted", _noise)

func _pickup(item: StringName) -> void:
	if item == &"panel_key":
		play_at("keys", actor.global_position, 5.0, -5.0)

func _silence_tenant() -> void:
	finished_run = true
	if is_instance_valid(pursuit):
		pursuit.stop()
		pursuit.queue_free()
	if is_instance_valid(breathing):
		breathing.stop()
		breathing.queue_free()

func _exit() -> void:
	_silence_tenant()
	play_at("unlock", Vector3(0,1,3.55), 8.0, -2.0)

func _pursue() -> void:
	if not finished_run and chase_delay <= 0.0 and not is_instance_valid(pursuit):
		chase_delay = rng.randf_range(25.0, 40.0)
		pursuit = play_at("pursuit", monster.global_position, 18.0, -8.0)
		pursuit.reparent(monster, true)

# Door hinges own their state. A sprint near a hinge must never play a latch.
func _check_doors() -> void:
	for door: Node3D in doors:
		if not is_instance_valid(door):
			continue
		var opened: bool = door.get("is_open")
		if opened == doors[door]:
			continue
		doors[door] = opened
		if is_instance_valid(door_voices.get(door)):
			var old := door_voices[door]
			old.stop()
			old.queue_free()
		door_voices[door] = play_at("open" if opened else "shut", door.global_position, Tuning.NOISE_DOOR, -3.0)

func _noise(at: Vector3, radius: float) -> void:
	if is_equal_approx(radius, Tuning.NOISE_BOTTLE):
		play_at("glass", at, radius)

func _quiet_approach() -> bool:
	return monster.has_method("is_stalking") and monster.call("is_stalking")

func _monster_step(at: Vector3) -> void:
	var sounds := ["step", "concrete", "metal" if at.y < -1.65 else "tile"]
	var quiet := _quiet_approach()
	play_at(sounds[_draw("monster", sounds.size())], at, 15.0, -16.0 if quiet else -5.0)

func _footstep(_surface: StringName) -> void:
	var bank := "road" if inside else "snow"
	var gain := -5.0 if inside else -7.0
	if not synthetic_steps and actor.get("is_crouching"):
		gain -= 6.0
	play_at(bank + str(_draw(bank, STEP_COUNT)), actor.global_position, 6.0, gain + rng.randf_range(-1.2, 0.6))

func start_interior() -> void:
	if inside:
		return
	inside = true
	_cue(_location())
	var threshold := Vector3(0,1,3.55)
	play_at("open", threshold, Tuning.NOISE_DOOR, -3.0)
	var entry := create_tween()
	entry.tween_interval(1.28)
	entry.tween_callback(play_at.bind("locked", threshold, 7.0, -9.0))

func play_at(sound: String, at: Vector3, distance: float, volume: float = -4.0) -> AudioStreamPlayer3D:
	var voice := AudioStreamPlayer3D.new()
	var path := "res://audio/%s.ogg" % sound
	voice.stream = load(path if ResourceLoader.exists(path) else "res://audio/%s.wav" % sound)
	voice.max_distance = distance
	voice.unit_size = 3.0
	voice.volume_db = volume + TRIM_DB
	voice.pitch_scale = rng.randf_range(0.94,1.06)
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
