extends RefCounted
## Pure state machine. The body supplies world observations and a patrol candidate.
const STALK_LIMIT := 7.5
const STALK_REST := 26.0
const WARNING_TIME := 0.68
const SIGHT_GRACE := 0.45
var stalking := false
var stalk_time := 0.0
var cooldown := 0.0
var warning := 0.0
var lost := 0.0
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

# A stealth approach is an investigation, so external state consumers need no new state.
# Only use a visible player's position. Losing sight freezes the last known target.
func _approach(delta: float, p: Dictionary) -> bool:
	cooldown = maxf(0.0, cooldown - delta)
	var behind: bool = p.get("behind", false) and p.sees and not p.hidden
	var limit: float = rules.get("MONSTER_KILL_DISTANCE", 1.2) + 1.65
	if not stalking and cooldown <= 0.0 and state in [&"PATROL", &"INVESTIGATE"] and behind and p.distance > limit:
		stalking = true
		stalk_time = STALK_LIMIT
		warning = 0.0
	if not stalking:
		return false
	stalk_time -= delta
	if behind and p.distance <= limit:
		warning += delta
	else:
		warning = 0.0
	if not behind or stalk_time <= 0.0 or warning >= WARNING_TIME:
		stalking = false
		cooldown = STALK_REST
		return false
	go(&"INVESTIGATE", p.player)
	return true

func tick(delta: float, perception: Dictionary) -> Dictionary:
	var p := perception
	var hidden: bool = p.hidden
	if state == &"CHASE" and hidden and not last_hidden and p.distance < rules.get("MONSTER_CLOSET_DISTANCE", 4.0):
		tracked_hiding = true
	if not hidden:
		tracked_hiding = false
	last_hidden = hidden
	if _approach(delta, p):
		return {"state": state, "target": target, "speed": 0.0 if warning > 0.0 else rules.get("MONSTER_INVESTIGATE_SPEED", 2.5), "looking": false}
	if state != &"KILL":
		if p.sees or tracked_hiding:
			lost = 0.0
			go(&"CHASE", p.player)
			if p.distance <= rules.get("MONSTER_KILL_DISTANCE", 1.2):
				state = &"KILL"
		elif state == &"CHASE":
			lost += delta
			if hidden or lost >= SIGHT_GRACE:
				go(&"SEARCH", target)
		elif p.light or p.sound != Vector3.INF:
			go(&"INVESTIGATE", p.player if p.light else p.sound)
		elif target == Vector3.INF:
			go(&"PATROL", p.patrol)
		elif p.arrived or wait >= 0.0:
			if wait < 0.0:
				match state:
					&"SEARCH": wait = rules.get("MONSTER_SEARCH_TIME", 8.0)
					&"INVESTIGATE": wait = rules.get("MONSTER_LOOK_AROUND_TIME", 3.0)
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