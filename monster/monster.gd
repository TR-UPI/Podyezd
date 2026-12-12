extends CharacterBody3D

signal step(at: Vector3)
signal chase_started
@export var ai_enabled := true
const Brain := preload("res://monster/monster_brain.gd")
var brain := Brain.new()
var heard := Vector3.INF
var scan := 0.0
var stride := 0.0
var time := 0.0
var next_point := Vector3.INF
var previous_goal := Vector3.INF
var points: Array[Node] = []
@onready var agent: NavigationAgent3D = $Agent

func _ready() -> void:
	var noise := get_node_or_null("/root/Noise")
	if noise:
		noise.connect("noise_emitted", _hear)
	if ResourceLoader.exists("res://core/tuning.gd"):
		var tuning := load("res://core/tuning.gd") as Script
		brain.rules = tuning.get_script_constant_map()
	points = get_tree().get_nodes_in_group("patrol_point")

func _hear(at: Vector3, radius: float) -> void:
	if ai_enabled and radius > 0.0 and global_position.distance_to(at) <= radius:
		heard = at

func get_face_anchor() -> Node3D:
	return $FaceAnchor

func get_state() -> StringName:
	return brain.state

func _perception(delta: float) -> Dictionary:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	var p := {"sees": false, "hidden": false, "distance": INF, "player": Vector3.ZERO,
		"light": false, "sound": heard, "patrol": next_point, "pause": randf_range(2.0,4.0),
		"arrived": previous_goal != Vector3.INF and agent.is_navigation_finished()}
	heard = Vector3.INF
	scan -= delta
	if player == null or not player.get("is_alive"):
		return p
	p.player = player.global_position
	p.distance = global_position.distance_to(player.global_position)
	p.hidden = player.get("is_hidden")
	var direction := player.global_position - global_position
	var cone := float(brain.rules.get("MONSTER_FOV", 90.0))
	var in_view: bool = p.distance <= brain.rules.get("MONSTER_SIGHT_RANGE", 15.0) and -global_basis.z.dot(direction.normalized()) >= cos(deg_to_rad(cone * 0.5))
	var lit: bool = scan <= 0.0 and player.get("flashlight_on") and p.distance <= brain.rules.get("MONSTER_LIGHT_RANGE", 25.0)
	if scan <= 0.0:
		scan = 0.2
	if not p.hidden and (in_view or lit):
		var camera := player.call("get_camera") as Camera3D
		var head := camera.global_position if camera else player.global_position + Vector3.UP * 1.6
		var ray := PhysicsRayQueryParameters3D.create($FaceAnchor.global_position, head, 1)
		if get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			p.sees = in_view
			p.light = lit
	return p

func _physics_process(delta: float) -> void:
	time += delta
	$Model.position.y = sin(time * 2.3) * 0.014
	if not ai_enabled or brain.state == &"KILL" or points.is_empty():
		return
	if NavigationServer3D.map_get_iteration_id(agent.get_navigation_map()) == 0:
		return
	if next_point == Vector3.INF:
		var point := points.pick_random() as Node3D
		next_point = point.global_position
		if next_point.distance_to(global_position) < 0.6:
			next_point = Vector3.INF
			return
	var old := brain.state
	var decision := brain.tick(delta, _perception(delta))
	if brain.state == &"KILL":
		velocity = Vector3.ZERO
		get_tree().get_first_node_in_group("player").call("play_death", self)
		return
	if brain.state == &"CHASE" and old != brain.state:
		chase_started.emit()
	if decision.target == next_point:
		next_point = Vector3.INF
	if previous_goal == Vector3.INF or previous_goal.distance_to(decision.target) > 0.18:
		previous_goal = decision.target
		agent.target_position = previous_goal
	var dir := Vector3.ZERO
	if decision.speed > 0.0 and not agent.is_navigation_finished():
		dir = agent.get_next_path_position() - global_position
		dir.y = 0.0
		dir = dir.normalized()
		if dir.length_squared() > 0.01:
			rotation.y = atan2(-dir.x, -dir.z)
	elif decision.looking:
		rotate_y(delta * 1.85)
	velocity = dir * float(decision.speed)
	velocity.y = -0.3 if is_on_floor() else -3.5
	move_and_slide()
	var distance := get_position_delta().length()
	stride += distance
	if stride >= 0.79:
		stride -= 0.79
		step.emit(global_position)
	var swing := sin(time * (12.0 if brain.state == &"CHASE" else 6.0)) * 0.47 if distance > 0.005 else 0.0
	$Model/LegL.rotation.x = swing
	$Model/LegR.rotation.x = -swing
	$Model/ArmL.rotation.x = -swing * 0.8
	$Model/ArmR.rotation.x = swing * 0.8
