extends RefCounted
## Pure state machine. The body supplies world observations and a patrol candidate.
var state: StringName = &"PATROL"
var target := Vector3.INF
var wait := -1.0
var tracked_hiding := false
var last_hidden := false
var rules: Dictionary

func _init(constants: Dictionary = {}) -> void:
	rules = constants

func go(next: StringName, point: Vector3) -> void:
	state = next
	target = point
	wait = -1.0

func tick(delta: float, perception: Dictionary) -> Dictionary:
	var p := perception
	var hidden: bool = p.hidden
	if state == &"CHASE" and hidden and not last_hidden and p.distance < rules.get("MONSTER_CLOSET_RANGE", 4.0):
		tracked_hiding = true
	if not hidden:
		tracked_hiding = false
	last_hidden = hidden
	if state != &"KILL":
		if p.sees or tracked_hiding:
			go(&"CHASE", p.player)
			if p.distance <= rules.get("MONSTER_KILL_RANGE", 1.2):
				state = &"KILL"
		elif state == &"CHASE":
			go(&"SEARCH", target)
		elif p.light or p.sound != Vector3.INF:
			go(&"INVESTIGATE", p.player if p.light else p.sound)
		elif target == Vector3.INF:
			go(&"PATROL", p.patrol)
		elif p.arrived or wait >= 0.0:
			if wait < 0.0:
				match state:
					&"SEARCH": wait = rules.get("MONSTER_SEARCH_TIME", 8.0)
					&"INVESTIGATE": wait = rules.get("MONSTER_INVESTIGATE_TIME", 3.0)
					_: wait = p.pause
			wait -= delta
			if wait <= 0.0:
				go(&"PATROL", p.patrol)
	var speed := 0.0
	if wait < 0.0:
		match state:
			&"PATROL": speed = rules.get("MONSTER_PATROL_SPEED", 1.8)
			&"INVESTIGATE", &"SEARCH": speed = rules.get("MONSTER_INVESTIGATE_SPEED", 2.5)
			&"CHASE": speed = rules.get("MONSTER_CHASE_SPEED", 4.8)
	return {"state": state, "target": target, "speed": speed, "looking": wait >= 0.0 and state != &"PATROL"}
