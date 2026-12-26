extends CharacterBody3D

signal step(at: Vector3)
signal chase_started
@export var ai_enabled := true
const Brain := preload("res://monster/monster_brain.gd")
var brain := Brain.new()
var heard := Vector3.INF
var opening_door := false
var scan := 0.0
var stride := 0.0
var motion := preload("res://monster/motion.gd").new()
var travel := 0.0
var recognition := 0.0
var startle_cooldown := 0.0
var next_point := Vector3.INF
var previous_goal := Vector3.INF
## Distance from a hinge beyond which an open panel can no longer touch the tenant.
const DOOR_CLEARANCE := 2.6
const DOOR_REACH := 1.65
const DOOR_OPEN_REACH := 1.15
const STUCK_LIMIT := 1.6
var passing_doors: Array[Node3D] = []
var entry_sides: Dictionary[Node3D, float] = {}
var doors: Array[Node3D] = []
var stuck_time := 0.0
var points: Array[Node] = []
var patrol_bag: Array[Node] = []
var first_sweep := true
var home: Marker3D
var witnessed: Node3D
var scan_yaw := 0.0
var seated := false
var stun_left := 0.0
var television: StaticBody3D
var ignore_player := false
@onready var agent: NavigationAgent3D = $Agent

func return_home() -> void:
	home = get_node("../Level/NavigationRegion3D/Interior/Flat12/Armchair")
	global_transform = home.global_transform
	velocity = Vector3.ZERO
	brain = Brain.new(brain.rules)
	brain.go(&"PATROL", global_position)
	brain.wait = 1.0
	television = home.get_node("../TenantTV")
	television.call("watch", true)
	seated = true
	stun_left = 0.0
	motion.dazed = 0.0
	motion.sitting = 1.0
	witnessed = null
	heard = Vector3.INF
	next_point = Vector3.INF
	previous_goal = Vector3.INF
	recognition = 0.0
	startle_cooldown = 0.0
	stuck_time = 0.0
	travel = 0.0
	_release_doors()
	reset_physics_interpolation()
	ai_enabled = true

func set_ignore_player(enabled: bool) -> void:
	ignore_player = enabled
	if not enabled:
		return
	heard = Vector3.INF
	witnessed = null
	if brain.state in [&"CHASE", &"SEARCH", &"INVESTIGATE"]:
		brain = Brain.new(brain.rules)
		next_point = Vector3.INF
		previous_goal = Vector3.INF
		recognition = 0.0
		stuck_time = 0.0
		velocity = Vector3.ZERO

func stun(seconds: float) -> void:
	if not ai_enabled or brain.state == &"KILL":
		return
	stun_left = seconds
	velocity = Vector3.ZERO
	travel = 0.0
	recognition = 0.0
	heard = Vector3.INF
	stuck_time = 0.0

func _in_cone(player: Node3D) -> bool:
	var offset := player.global_position - global_position
	var cone := float(brain.rules.get("MONSTER_SIGHT_ANGLE_DEG", 90.0))
	var sight := float(brain.rules.get("MONSTER_SIGHT_RANGE", 15.0))
	# Sneaking reduces peripheral detection, but cannot break an active chase.
	if player.get("is_crouching") and not player.get("flashlight_on") and brain.state != &"CHASE" and not brain.stalking:
		sight = minf(sight, Tuning.SNEAK_SIGHT_RANGE)
		cone = minf(cone, Tuning.SNEAK_SIGHT_ANGLE_DEG)
	return offset.length() <= sight and -global_basis.z.dot(offset.normalized()) >= cos(deg_to_rad(cone * 0.5))

func _sight_ray(to: Vector3) -> Dictionary:
	var eye := global_position + Vector3.UP * (1.72 - 0.47 * motion.sitting)
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye, to, 1 | 8))

# Called before the player moves inside. Never infer a sighting from chase state or proximity.
func observe_cover(spot: Node3D, player: CharacterBody3D) -> void:
	witnessed = null
	if ignore_player or not ai_enabled or stun_left > 0.0 or not _in_cone(player):
		return
	var camera := player.call("get_camera") as Camera3D
	if _sight_ray(camera.global_position).is_empty():
		witnessed = spot

func _ready() -> void:
	motion.bind($Model)
	# Doors and pickups share the interaction layer. Only solid props should block a route.
	set_collision_mask_value(4, true)
	for item: Node in get_tree().get_nodes_in_group(&"interactable"):
		if item is Node3D and &"is_open" in item and &"is_exit" in item:
			doors.append(item as Node3D)
		elif item is PhysicsBody3D and not item.is_in_group(&"hide_spot"):
			add_collision_exception_with(item)
	var noise := get_node_or_null("/root/Noise")
	if noise:
		noise.connect("noise_emitted", _hear)
	if ResourceLoader.exists("res://core/tuning.gd"):
		var tuning := load("res://core/tuning.gd") as Script
		brain.rules = tuning.get_script_constant_map()
	if brain.rules.is_empty():
		brain.rules = {
			"MONSTER_PATROL_SPEED": Tuning.MONSTER_PATROL_SPEED,
			"MONSTER_INVESTIGATE_SPEED": Tuning.MONSTER_INVESTIGATE_SPEED,
			"MONSTER_CHASE_SPEED": Tuning.MONSTER_CHASE_SPEED,
			"MONSTER_SIGHT_RANGE": Tuning.MONSTER_SIGHT_RANGE,
			"MONSTER_SIGHT_ANGLE_DEG": Tuning.MONSTER_SIGHT_ANGLE_DEG,
			"MONSTER_FLASHLIGHT_RANGE": Tuning.MONSTER_FLASHLIGHT_RANGE,
			"MONSTER_KILL_DISTANCE": Tuning.MONSTER_KILL_DISTANCE,
			"MONSTER_CLOSET_DISTANCE": Tuning.MONSTER_CLOSET_DISTANCE,
			"MONSTER_LOOK_AROUND_TIME": Tuning.MONSTER_LOOK_AROUND_TIME,
			"MONSTER_SEARCH_TIME": Tuning.MONSTER_SEARCH_TIME,
		}
	points = get_tree().get_nodes_in_group("patrol_point")

func _hear(at: Vector3, radius: float) -> void:
	if ignore_player:
		return
	if ai_enabled and stun_left <= 0.0 and not opening_door and radius > 0.0 and global_position.distance_to(at) <= radius:
		heard = at

func get_face_anchor() -> Node3D:
	return $FaceAnchor

func is_stalking() -> bool:
	return stun_left <= 0.0 and brain.stalking

func get_state() -> StringName:
	return &"STUNNED" if stun_left > 0.0 else brain.state

# A footfall around a corner can lead to a short flanking route. Work from that
# single observation, never from the live position of a player behind cover.
func _flank(sound: Vector3, back: Vector3) -> Vector3:
	var nav := agent.get_navigation_map()
	var rear := sound + back*3.35
	var goal := NavigationServer3D.map_get_closest_point(nav, rear)
	if goal.distance_to(rear) > 0.4 or absf(goal.y-sound.y) > 0.22:
		return sound
	var eye := Vector3.UP * 1.45
	var ray := PhysicsRayQueryParameters3D.create(goal+eye, sound+eye, 1 | 8)
	if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
		return sound
	var route := NavigationServer3D.map_get_path(nav, global_position, goal, true)
	if route.size() < 2 or route[-1].distance_to(goal) > 0.3:
		return sound
	var length := 0.0
	for i in range(1, route.size()):
		length += route[i-1].distance_to(route[i])
		if Geometry3D.get_closest_point_to_segment(sound,route[i-1],route[i]).distance_to(sound) < 2.3:
			return sound
	return goal if length < global_position.distance_to(sound) + 4.0 else sound

func _perception(delta: float) -> Dictionary:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	var nav_done := false
	if previous_goal != Vector3.INF:
		var final_pos := agent.get_final_position()
		var flat_dist := Vector2(global_position.x - final_pos.x, global_position.z - final_pos.z).length()
		nav_done = agent.is_navigation_finished() or (flat_dist <= agent.target_desired_distance and absf(global_position.y - final_pos.y) < 1.1) or stuck_time >= STUCK_LIMIT
	if stuck_time >= STUCK_LIMIT:
		stuck_time = 0.0
	var p := {"sees": false, "hidden": false, "distance": INF, "player": Vector3.ZERO,
		"light": false, "sound": heard, "patrol": next_point, "pause": randf_range(Tuning.MONSTER_WAIT_MIN, Tuning.MONSTER_WAIT_MAX),
		"arrived": nav_done}
	heard = Vector3.INF
	scan -= delta
	if ignore_player or player == null or not player.get("is_alive"):
		return p
	p.player = player.global_position
	p.distance = global_position.distance_to(player.global_position)
	p.hidden = player.get("is_hidden")
	p.invulnerable = player.get("god_mode") == true
	if not p.hidden:
		witnessed = null
	elif is_instance_valid(witnessed):
		p.witnessed = true
		var approach: Vector3 = witnessed.call("inspection_point")
		p.approach = approach
		var hit := _sight_ray(witnessed.global_position + Vector3.UP * 0.42)
		p.can_inspect = global_position.distance_to(approach) < 0.68 and (hit.is_empty() or hit.collider == witnessed)
	var camera := player.call("get_camera") as Camera3D
	var direction := player.global_position - global_position
	var in_view := _in_cone(player)
	var lit: bool = scan <= 0.0 and player.get("flashlight_on") and p.distance <= brain.rules.get("MONSTER_FLASHLIGHT_RANGE", 25.0)
	if scan <= 0.0:
		scan = 0.2
	if not p.hidden and (in_view or lit):
		var head := camera.global_position if camera else player.global_position + Vector3.UP * 1.6
		if _sight_ray(head).is_empty():
			p.sees = in_view
			p.light = lit
			if camera and absf(direction.y) < 1.35:
				var back := camera.global_basis.z.slide(Vector3.UP).normalized()
				var offset := -direction.slide(Vector3.UP).normalized()
				p.behind = back.dot(offset) > 0.53
	if camera and not p.hidden and not p.sees and not p.light and p.sound != Vector3.INF \
			and brain.cooldown <= 0.0 and brain.state in [&"PATROL", &"INVESTIGATE"] \
			and p.distance > 3.5 and absf(direction.y) < 0.55 and p.sound.distance_to(p.player) < 0.15:
		var rear := camera.global_basis.z.slide(Vector3.UP).normalized()
		if rear.dot(-direction.normalized()) < 0.53:
			p.sound = _flank(p.sound, rear)
	return p

# Visit each marker before repeating a route. If the entrance was empty,
# sweep downstairs first instead of going straight back up the same stairs.
func _patrol_goal() -> Vector3:
	if home and global_position.distance_to(home.global_position) > 0.65:
		return home.global_position
	if patrol_bag.is_empty():
		patrol_bag.assign(points)
		patrol_bag.shuffle()
	var selected := patrol_bag.size() - 1
	if first_sweep and brain.state == &"INVESTIGATE":
		var entrance := get_tree().get_first_node_in_group("interior_entry") as Node3D
		if entrance and global_position.distance_to(entrance.global_position) < 2.0:
			for i in patrol_bag.size():
				var point := patrol_bag[i] as Node3D
				if point.global_position.y < entrance.global_position.y - 1.0:
					selected = i
					break
	first_sweep = false
	var goal := patrol_bag.pop_at(selected) as Node3D
	if goal.global_position.distance_to(global_position) < 0.6 and not patrol_bag.is_empty():
		goal = patrol_bag.pop_back() as Node3D
	return goal.global_position

# The baked navmesh knows nothing about doors. A slide can stop flush against a closed
# panel without reporting it, so also probe one short step ahead.
func _try_door(dir: Vector3) -> void:
	var touched: Array[Node3D] = []
	for i in get_slide_collision_count():
		touched.append(get_slide_collision(i).get_collider() as Node3D)
	var probe := KinematicCollision3D.new()
	if test_move(global_transform.translated(Vector3.UP * 0.05), dir * 0.12, probe):
		touched.append(probe.get_collider() as Node3D)
	for door: Node3D in touched:
		if door and &"is_open" in door and &"is_exit" in door and door not in doors:
			doors.append(door)
	for door: Node3D in doors:
		if not is_instance_valid(door):
			continue
		if door.get("is_exit") or not door.has_method("interact"):
			continue
		if door in passing_doors and door.call("is_closing"):
			continue
		if absf(door.global_position.y - global_position.y) >= 1.2 and door not in touched:
			continue
		var flat_dist := Vector2(door.global_position.x - global_position.x, door.global_position.z - global_position.z).length()
		if door.get("is_open"):
			# Leaving a flat opens the door onto the landing, across the route to the stairs.
			# Slip past the open panel instead of pressing into it forever.
			if (door in touched or flat_dist < DOOR_REACH) and door not in passing_doors:
				_begin_crossing(door)
		else:
			var ahead := (door.global_position - global_position).slide(Vector3.UP).dot(dir) > 0.0
			if door in touched or (flat_dist < DOOR_OPEN_REACH and ahead):
				# Open away from the approaching tenant without following his own latch noise.
				opening_door = true
				door.call("interact", self)
				opening_door = false
				if door not in passing_doors:
					_begin_crossing(door)
				break

# The marker stays fixed while the panel swings around the hinge.
func _door_offset(door: Node3D, point: Vector3) -> Vector3:
	var marker := door.get_parent_node_3d()
	var at := marker.to_local(point)
	at.z -= door.position.z
	return at

func _begin_crossing(door: Node3D) -> void:
	entry_sides[door] = signf(_door_offset(door, global_position).z)
	passing_doors.append(door)
	add_collision_exception_with(door)

func _release_doors() -> void:
	for door: Node3D in passing_doors.duplicate():
		if is_instance_valid(door) and door.call("is_closing"):
			continue
		if is_instance_valid(door) and door.get("is_open"):
			var at := _door_offset(door, global_position)
			if at.z * entry_sides[door] < -0.68 and absf(at.y) < 1.2:
				var player := get_tree().get_first_node_in_group(&"player") as Node3D
				if player:
					var other := _door_offset(door, player.global_position)
					if absf(other.z) < 0.56 and absf(other.x) < float(door.get("width")) * 0.5 + 0.4 and absf(other.y) < 1.2:
						continue
				opening_door = true
				door.call("interact", self)
				opening_door = false
				continue
			elif door.global_position.distance_to(global_position) < DOOR_CLEARANCE:
				continue
		entry_sides.erase(door)
		passing_doors.erase(door)
		if is_instance_valid(door):
			remove_collision_exception_with(door)

func _physics_process(delta: float) -> void:
	motion.dazed = move_toward(motion.dazed, 1.0 if stun_left > 0.0 else 0.0, delta * 6.0)
	motion.sitting = move_toward(motion.sitting, 1.0 if seated else 0.0, delta * 2.6)
	motion.peek = smoothstep(0.0, 0.55, brain.inspection) if brain.state != &"KILL" else 0.0
	motion.pose(delta, travel, brain.state == &"CHASE", brain.stalking, brain.state == &"KILL")
	$FaceAnchor.global_position = motion.head.to_global(Vector3(0,0.105,-0.15))
	travel = 0.0
	if not ai_enabled or brain.state == &"KILL" or points.is_empty():
		return
	if stun_left > 0.0:
		stun_left = maxf(0.0, stun_left - delta)
		return
	if NavigationServer3D.map_get_iteration_id(agent.get_navigation_map()) == 0:
		return
	# Do not consume a patrol marker during a chase or an investigation.
	if next_point == Vector3.INF and (brain.target == Vector3.INF or brain.wait >= 0.0):
		if brain.target != Vector3.INF or heard == Vector3.INF:
			next_point = _patrol_goal()
	var old := brain.state
	var perception := _perception(delta)
	var by_chair := home != null and global_position.distance_to(home.global_position) < 0.65
	if by_chair:
		perception.pause = 1.0
		if seated and television.get("powered"):
			brain.wait = 1.0
	var was_stalking := brain.stalking
	var inspecting := brain.inspection > 0.0
	var waiting := brain.wait >= 0.0
	var decision := brain.tick(delta, perception)
	if brain.tracked_hiding and brain.state == &"SEARCH":
		witnessed = null
	if old == &"PATROL" and brain.state != old:
		next_point = Vector3.INF
	var was_seated := seated
	seated = by_chair and brain.state == &"PATROL" and brain.wait >= 0.0
	if television and was_seated != seated:
		television.call("watch", seated)
	if seated:
		rotation.y = rotate_toward(rotation.y, home.rotation.y, delta * 4.5)
		global_position = global_position.move_toward(home.global_position, delta * 1.2)
	if not inspecting and brain.inspection > 0.0:
		witnessed.call("inspect")
		var audio := get_node_or_null("../Audio")
		if audio:
			audio.call("play_at", "timber", witnessed.global_position, 5.0, -6.0)
	if not waiting and decision.looking:
		scan_yaw = rotation.y
	startle_cooldown = maxf(0.0, startle_cooldown - delta)
	recognition = maxf(0.0, recognition - delta)
	if brain.state == &"KILL":
		velocity = Vector3.ZERO
		motion.reach = smoothstep(0.75, 1.15, float(perception.distance))
		var facing: Vector3 = (perception.player - global_position).slide(Vector3.UP)
		if facing.length_squared() > 0.001:
			rotation.y = atan2(-facing.x, -facing.z)
		if perception.hidden:
			witnessed.call("set_occupied", false)
		get_tree().get_first_node_in_group("player").call("play_death", self)
		return
	if brain.state == &"CHASE" and old != brain.state:
		if not was_stalking and old != &"SEARCH" and startle_cooldown <= 0.0:
			recognition = 0.38
			startle_cooldown = 5.0
		chase_started.emit()
	if brain.state != &"CHASE":
		recognition = 0.0
	if brain.state == &"PATROL" and decision.target == next_point:
		next_point = Vector3.INF
	if previous_goal == Vector3.INF or previous_goal.distance_to(decision.target) > 0.18:
		previous_goal = decision.target
		agent.target_position = previous_goal
		stuck_time = 0.0
	var dir := Vector3.ZERO
	if decision.speed > 0.0 and not agent.is_navigation_finished():
		dir = agent.get_next_path_position() - global_position
		dir.y = 0.0
		dir = dir.normalized()
		if dir.length_squared() > 0.01:
			var heading := atan2(-dir.x, -dir.z)
			rotation.y = rotate_toward(rotation.y, heading, delta * (10.0 if brain.state == &"CHASE" else 4.5))
			motion.look = clampf(angle_difference(rotation.y, heading), -0.72, 0.72)
	elif brain.inspection > 0.0:
		var offset: Vector3 = perception.player - global_position
		rotation.y = rotate_toward(rotation.y, atan2(-offset.x, -offset.z), delta * 9.0)
	elif decision.looking:
		rotation.y = rotate_toward(rotation.y, scan_yaw + 0.62 * sin(brain.wait * 2.5), delta * 1.5)
	if recognition > 0.0 or (by_chair and motion.sitting > 0.15):
		dir = Vector3.ZERO
	velocity = dir * float(decision.speed)
	velocity.y = -0.3 if is_on_floor() else -3.5
	move_and_slide()
	_release_doors()
	if not dir.is_zero_approx():
		_try_door(dir)
	travel = get_position_delta().slide(Vector3.UP).length()
	if float(decision.speed) > 0.0 and recognition <= 0.0 and brain.wait < 0.0 and brain.state != &"CHASE":
		if travel < float(decision.speed) * delta * 0.2:
			stuck_time += delta
		else:
			stuck_time = maxf(0.0, stuck_time - delta * 2.0)
	else:
		stuck_time = 0.0
	stride += travel
	if stride >= 0.79:
		stride -= 0.79
		step.emit(global_position)
