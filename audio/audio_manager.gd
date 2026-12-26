extends Node3D

const BED_DB := {"outside": -17.0, "stairwell": -18.0, "underground": -20.0, "room": -25.0}
const TRIM_DB := -6.0
const STEP_COUNT := 6
const FLAT := AABB(Vector3(4.1, -0.2, -3.5), Vector3(7.1, 2.95, 7.4))
const PASSAGE := AABB(Vector3(2.2, 2.8, -3.5), Vector3(1.9, 2.95, 3.5))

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
const CLOSE_RANGE := 7.0
const RELEASE_RANGE := 8.0
var scene_bus: StringName
var tenant_bus: StringName
var muffled := AudioEffectLowPassFilter.new()
var reflection := AudioEffectReverb.new()
var cover_delay := 0.0
var obstructed := false
var scene_root: Node
var isolated := false
var tension := 0.0
var exhaustion := 0.0
var pulse_delay := 0.0
var air_delay := 0.0
var sting_delay := 0.0
var search_gain := 0.0
var pulse: AudioStreamPlayer
var air: AudioStreamPlayer
var sting: AudioStreamPlayer
var breath_delay := 4.0
var breathing: AudioStreamPlayer3D
var finished_run := false
# House sounds are cosmetic. Never send them to the AI's Noise bus.
const DETAILS := {
	"outside": ["swing", "draft"],
	"stairwell": ["radiator", "rattle", "draft"],
	"room": ["timber", "rattle", "tap", "compressor"],
	"underground": ["drain", "radiator"]
}
const NEIGHBOUR_CLIPS := ["television", "cough", "peephole", "timber", "compressor"]
var neighbours: Dictionary[Node3D, String] = {}
var neighbour_delay := 3.0
var detail: AudioStreamPlayer3D
var last_detail := ""
var detail_delay := 0.0
var zone := ""
var remaining := 0.0
var quiet := 0.0
var decks: Dictionary = {}
var previous: Dictionary = {}
var rng := RandomNumberGenerator.new()
var takes: Dictionary[String, Array] = {}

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
	if at.x < -4.2 and at.z < 0.0 and absf(at.y) < 1.0:
		return "underground"
	var height := roundf(at.y / 3.0) * 3.0
	if PASSAGE.has_point(at) or (height >= 3 and height <= 9 and FLAT.has_point(at - Vector3.UP * height)):
		return "room"
	# Hysteresis around the half-landing prevents chatter on the basement stairs.
	if at.y < (-1.25 if zone == "underground" else -1.65):
		return "underground"
	return "stairwell"

func _hush() -> void:
	if is_instance_valid(detail) and not detail.is_queued_for_deletion():
		var voice := detail
		detail = null
		var fade := voice.create_tween()
		fade.tween_property(voice, "volume_db", -65.0, 0.35)
		fade.tween_callback(voice.queue_free)

func _detail_origin(clip: String) -> Vector3:
	var level := get_node("../Level") as Node3D
	if zone == "outside":
		if clip == "swing":
			var swing := level.get_node("Yard/Model").find_child("Качели*", true, false) as MeshInstance3D
			if swing:
				return swing.to_global(swing.get_aabb().get_center())
		return actor.global_position + Vector3(-3, 2, -4)
	if zone == "underground":
		if actor.global_position.x < -4.2:
			return level.to_global(Vector3(-4.92, 1.04, -2.77))
		return level.to_global(Vector3(3.65, -0.65, 3.8) if clip == "drain" else Vector3(-3.64, -0.7, 6.2))
	if zone == "room":
		var height := roundf(actor.global_position.y / 3.0) * 3.0
		if clip in ["tap", "compressor"]:
			return level.to_global(Vector3(5.36, height + 0.85, -0.63 if height == 3.0 else -2.91))
		return level.to_global(Vector3(10.25, height + 0.1, 2.75) if clip == "timber" else Vector3(9.78, height + 1.66, -3.4))
	var floor_id := clampi(roundi(level.to_local(actor.global_position).y / 3.0) + 1, 1, 5)
	var landing := level.get_node("NavigationRegion3D/Interior/Floor%d" % floor_id)
	if clip == "radiator":
		return landing.get_node("Panel0").global_position
	return landing.get_node("Window").global_position

# Only a subset of the occupied flats will react in a run. All sources use
# the ambient detail voice so a chase can cut them without emitting AI noise.
func _bind_neighbours() -> void:
	var hall := get_node("../Level/NavigationRegion3D/Interior")
	for floor_id in range(1, 6):
		var options: Array[Node3D] = []
		for j in 3:
			options.append(hall.get_node("Floor%d/Panel%d" % [floor_id, j]))
		var east := hall.get_node_or_null("EastDoor%d" % (floor_id - 1)) as Node3D
		if east:
			options.append(east)
		for i in rng.randi_range(1, 2):
			var panel := options.pop_at(rng.randi_range(0, options.size() - 1)) as Node3D
			neighbours[panel] = NEIGHBOUR_CLIPS[_draw("neighbours", NEIGHBOUR_CLIPS.size())]

func _neighbour_event(delta: float) -> void:
	neighbour_delay -= delta
	if neighbour_delay > 0.0 or zone != "stairwell" or tension >= 0.15 or is_instance_valid(detail):
		return
	neighbour_delay = 0.18
	var ear := actor.global_position + Vector3.UP * 1.32
	for panel: Node3D in neighbours:
		var at := panel.global_position
		if ear.distance_squared_to(at) > 2.25:
			continue
		var clip := neighbours[panel]
		neighbours.erase(panel)
		detail = play_at(clip, at, 4.6, -13.0 if clip != "television" else -18.0)
		detail.attenuation_filter_cutoff_hz = 1250.0
		detail.attenuation_filter_db = -14.0
		detail.unit_size = 1.75
		detail.pitch_scale = rng.randf_range(0.82, 0.97)
		last_detail = clip
		detail_delay = maxf(detail_delay, 9.0)
		neighbour_delay = rng.randf_range(11.0, 19.0)
		return

func _house_sounds(delta: float) -> void:
	if finished_run or (inside and (monster.call("get_state") in [&"CHASE", &"KILL"] or _quiet_approach())):
		_hush()
		detail_delay = maxf(detail_delay, 7.0)
		return
	if inside:
		_neighbour_event(delta)
	detail_delay -= delta
	if detail_delay > 0.0 or is_instance_valid(detail):
		return
	var clips: Array = DETAILS[zone].duplicate()
	if zone == "underground" and actor.global_position.x < -4.2:
		clips = ["drain", "chute"]
	if zone == "room" and actor.global_position.y > 8.0:
		clips.erase("tap")
	clips.erase(last_detail)
	var clip: String = clips[rng.randi_range(0, clips.size()-1)]
	var at := _detail_origin(clip)
	var radius := 23.0 if zone == "outside" else 12.0
	detail = play_at(clip, at, radius, -9.0 if clip in ["drain","rattle"] else -12.0)
	detail.unit_size = 5.0
	detail.pitch_scale = rng.randf_range(0.84, 1.07)
	last_detail = clip
	detail_delay = rng.randf_range(15.0, 31.0)

func _power_click(on: bool) -> void:
	if on and inside and not finished_run:
		var panel := get_node("../Level/Items/FuseBox") as Node3D
		play_at("relay", panel.global_position, 7.5, -10.0)

func _cue(id: String) -> void:
	if id != zone:
		_hush()
		detail_delay = rng.randf_range(2.5, 5.0) if id != "stairwell" else rng.randf_range(6.0, 10.0)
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
		if id == zone and not (inside and monster.call("get_state") == &"CHASE"):
			target = (1.0 - 0.85 * tension) * db_to_linear(BED_DB[id]) * clampf(remaining / 1.5, 0.0, 1.0)
		var gain := move_toward(bed.volume_linear, target, db_to_linear(BED_DB[id]) * delta)
		if gain <= 0.00001 and id != zone:
			bed.stop()
		else:
			bed.volume_linear = maxf(gain, 0.00001)

func _physics_process(delta: float) -> void:
	if not is_instance_valid(actor):
		return
	if finished_run:
		return
	if inside:
		_acoustics(delta)
	_update_pursuit(delta)
	_ambience(delta)
	_house_sounds(delta)
	if inside:
		_check_doors()
		breath_delay -= delta
		if breath_delay <= 0.0 and monster.global_position.distance_to(actor.global_position) < 5.0 and not _quiet_approach():
			breathing = play_at("breath", monster.global_position + Vector3.UP * 1.7, 5.0, -8.0)
			breathing.reparent(monster, true)
			breathing.bus = tenant_bus
			breath_delay = rng.randf_range(2.2, 3.6) if isolated else rng.randf_range(8.0, 16.0)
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
	_setup_mix()
	_bind_neighbours()
	pulse = _personal("pulse")
	air = _personal("winded")
	sting = _personal("spotted")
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
		game.connect("power_changed", _power_click)
		game.connect("player_escaped", _exit)
		game.connect("player_died", _silence_tenant)
	if actor.has_signal(&"died"):
		actor.connect(&"died", func() -> void:
			if game.get("lives") == 0:
				_silence_tenant()
			else:
				sting.stop()
				_isolate(false)
				tension = 0.0
		)
	if actor.has_signal("footstep"):
		actor.connect("footstep", _footstep)
	for slot: String in ["ExitDoor", "FlatDoor", "Door8", "Door8Back", "Door16", "ServiceDoor"]:
		var marker := get_node_or_null("../Level/Items/" + slot)
		if marker and marker.get_child_count() > 0:
			var door := marker.get_child(0) as Node3D
			if door and "is_open" in door:
				doors[door] = door.get("is_open")
	var cabinet := get_node("../Level/NavigationRegion3D/Interior/Flat16/SlidingPanel") as Node3D
	cabinet.connect("slid", func() -> void:
		var wood := play_at("timber", cabinet.global_position, 4.0, -9.0)
		wood.pitch_scale = 1.19 if cabinet.get("opened") else 0.92
	)
	monster.connect("step", _monster_step)
	monster.connect("chase_started", _pursue)
	var noise := get_node_or_null("/root/Noise")
	if noise:
		noise.connect("noise_emitted", _noise)

func _pickup(item: StringName) -> void:
	if item == &"panel_key":
		play_at("keys", actor.global_position, 5.0, -5.0)

func _silence_tenant() -> void:
	if finished_run:
		return
	finished_run = true
	for bed: AudioStreamPlayer in tracks.values():
		bed.stop()
	AudioServer.set_bus_mute(AudioServer.get_bus_index(tenant_bus), true)
	for voice: AudioStreamPlayer in [pulse, air, sting]:
		voice.stop()
	tension = 0.0
	_isolate(false)
	_hush()
	if is_instance_valid(pursuit):
		pursuit.stop()
		pursuit.queue_free()
	if is_instance_valid(breathing):
		breathing.stop()
		breathing.queue_free()

func _exit() -> void:
	_silence_tenant()
	play_at("unlock", Vector3(0,1,3.55), 8.0, -2.0)

# Route every in-level player, including later door, keypad and pickup
# sounds, through one local bus. Master remains under the volume slider.
func _setup_mix() -> void:
	scene_root = get_parent().get_parent().get_parent()
	scene_bus = StringName("Level_%d" % get_instance_id())
	AudioServer.add_bus()
	AudioServer.set_bus_name(AudioServer.bus_count - 1, scene_bus)
	tenant_bus = StringName("Tenant_%d" % get_instance_id())
	AudioServer.add_bus()
	var index := AudioServer.bus_count - 1
	AudioServer.set_bus_name(index, tenant_bus)
	muffled.cutoff_hz = 18000.0
	reflection.room_size = 0.54
	reflection.damping = 0.75
	reflection.wet = 0.13
	reflection.dry = 1.0
	AudioServer.add_bus_effect(index, muffled)
	AudioServer.add_bus_effect(index, reflection)
	for node: Node in scene_root.find_children("*", "", true, false):
		_route_sound(node)
	get_tree().node_added.connect(_route_sound)

# A closed door, slab or wall filters the tenant alone. Never muffle the HUD or scream.
func _acoustics(delta: float) -> void:
	cover_delay -= delta
	if cover_delay <= 0.0:
		cover_delay = 0.12
		var ear := actor.global_position + Vector3.UP * 1.48
		var source := monster.global_position + Vector3.UP * 1.32
		var ray := PhysicsRayQueryParameters3D.create(ear, source, 1 | 8)
		obstructed = bool(actor.get("is_hidden")) or not get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
	var blend := 1.0 - exp(-delta * 16.0)
	var index := AudioServer.get_bus_index(tenant_bus)
	var gain := AudioServer.get_bus_volume_db(index)
	AudioServer.set_bus_volume_db(index, lerpf(gain, -10.0 if obstructed else 0.0, blend))
	muffled.cutoff_hz = lerpf(muffled.cutoff_hz, 1050.0 if obstructed else 18000.0, blend)
	reflection.wet = lerpf(reflection.wet, 0.055 if zone == "room" else 0.15, blend)

func _route_sound(node: Node) -> void:
	if node is AudioStreamPlayer or node is AudioStreamPlayer3D or node is AudioStreamPlayer2D:
		if node != pursuit and scene_root.is_ancestor_of(node) and node.get("bus") == &"Master":
			node.set("bus", scene_bus)

func _isolate(on: bool) -> void:
	if isolated == on:
		return
	isolated = on
	AudioServer.set_bus_mute(AudioServer.get_bus_index(scene_bus), on)

# Personal sounds and the tenant stay audible when nearby chase audio is isolated.
func _personal(clip: String) -> AudioStreamPlayer:
	var voice := AudioStreamPlayer.new()
	voice.stream = load("res://audio/" + clip + ".wav")
	add_child(voice)
	voice.bus = &"Master"
	return voice

func _pursue() -> void:
	if finished_run:
		return
	_hush()
	if sting_delay <= 0.0:
		sting.volume_db = -9.0
		sting.play()
		sting_delay = 3.0
	air_delay = minf(air_delay, 0.48)
	breath_delay = minf(breath_delay, 0.32)

func _search_music(searching: bool, chasing: bool, delta: float) -> void:
	if searching and not is_instance_valid(pursuit):
		pursuit = AudioStreamPlayer3D.new()
		var cue := preload("res://audio/pursuit.ogg").duplicate() as AudioStreamOggVorbis
		cue.loop = true
		pursuit.stream = cue
		pursuit.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
		pursuit.panning_strength = 0.0
		pursuit.volume_db = -70.0
		monster.add_child(pursuit)
		pursuit.play()
	if not is_instance_valid(pursuit):
		return
	search_gain = move_toward(search_gain, 1.0 if searching else 0.0, delta / (0.65 if searching else 4.0))
	if chasing or search_gain <= 0.0:
		search_gain = 0.0
		pursuit.stop()
		pursuit.queue_free()
		pursuit = null
	else:
		pursuit.volume_db = -17.0 + linear_to_db(search_gain)

func _update_pursuit(delta: float) -> void:
	var state: StringName = monster.call("get_state") if inside else &"PATROL"
	var chasing := state == &"CHASE"
	var searching := state == &"SEARCH"
	var distance := actor.global_position.distance_to(monster.global_position)
	_isolate(chasing and distance <= (RELEASE_RANGE if isolated else CLOSE_RANGE))
	_search_music(searching, chasing, delta)
	# No distance cues during unseen patrol, investigation or stalking.
	var target := 0.45 if searching else 0.0
	if chasing:
		var camera := get_viewport().get_camera_3d()
		var in_frame := not obstructed and camera and camera.is_position_in_frustum(monster.global_position + Vector3.UP * 1.5)
		target = lerpf(0.92, 0.64, smoothstep(2.0, 13.0, distance))
		if in_frame:
			target += 0.08
	tension = move_toward(tension, target, delta / (0.32 if target > tension else 7.0))
	var hidden := bool(actor.get("is_hidden"))
	var sprint := not hidden and "is_sprinting" in actor and bool(actor.get("is_sprinting"))
	exhaustion = move_toward(exhaustion, 1.0 if sprint else 0.0, delta / (3.0 if sprint else 6.0))
	sting_delay -= delta
	pulse_delay -= delta
	air_delay -= delta
	if pulse_delay <= 0.0 and tension > 0.12:
		pulse.volume_db = lerpf(-32.0, -10.0, tension)
		pulse.pitch_scale = lerpf(0.85, 1.08, tension)
		pulse.play()
		pulse_delay = 60.0 / lerpf(66.0, 148.0, tension)
	var effort := maxf(tension, exhaustion)
	air.volume_db = lerpf(-28.0, -13.0, effort) - (8.0 if hidden else 0.0)
	if air_delay <= 0.0 and (hidden or effort > 0.24):
		air.pitch_scale = rng.randf_range(0.9, 1.0) + 0.18 * effort
		air.stream = _take("winded")
		air.play()
		air_delay = rng.randf_range(3.6, 5.5) if hidden else lerpf(3.1, 1.63, effort)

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
	if is_equal_approx(radius, Tuning.NOISE_KNOCK):
		_hush()
		neighbour_delay = 9.0
		detail_delay = maxf(detail_delay, 9.0)
	if is_equal_approx(radius, Tuning.NOISE_BOTTLE):
		play_at("glass", at, radius)

func _quiet_approach() -> bool:
	return monster.has_method("is_stalking") and monster.call("is_stalking")

func _monster_step(at: Vector3) -> void:
	var sounds := ["step", "concrete", "metal" if at.y < -1.65 else "tile"]
	var quiet := _quiet_approach()
	play_at(sounds[_draw("monster", sounds.size())], at, 15.0, -16.0 if quiet else -5.0).bus = tenant_bus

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

# Recorded clips ship as name.wav plus other takes name_1.wav, name_2.wav (art/src/house_sounds.py).
# Draw from a shuffle bag so the same take never plays twice in a row.
func _take(sound: String) -> AudioStream:
	if not takes.has(sound):
		var path := "res://audio/%s.ogg" % sound
		var paths: Array = [path if ResourceLoader.exists(path) else "res://audio/%s.wav" % sound]
		var i := 1
		while ResourceLoader.exists("res://audio/%s_%d.wav" % [sound, i]):
			paths.append("res://audio/%s_%d.wav" % [sound, i])
			i += 1
		takes[sound] = paths
	var found: Array = takes[sound]
	return load(found[_draw("take_" + sound, found.size())] if found.size() > 1 else found[0])

func play_at(sound: String, at: Vector3, distance: float, volume: float = -4.0) -> AudioStreamPlayer3D:
	var voice := AudioStreamPlayer3D.new()
	voice.stream = _take(sound)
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
	if scene_bus != &"":
		get_tree().node_added.disconnect(_route_sound)
		for bus: StringName in [tenant_bus, scene_bus]:
			var index := AudioServer.get_bus_index(bus)
			if index > 0:
				AudioServer.remove_bus(index)
	for track: AudioStreamPlayer in tracks.values():
		if is_instance_valid(track):
			track.stop()
			track.stream = null
	tracks.clear()
