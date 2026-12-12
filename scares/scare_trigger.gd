extends Area3D

@export var one_shot := true
var used := false
var shadow: Node3D
var actor: Node3D
@onready var audio := get_node("../../Audio")
@onready var interior := get_node("../../Level/NavigationRegion3D/Interior")

func _ready() -> void:
	set_physics_process(false)
	if name == &"Ring":
		var game := get_node_or_null("/root/Game")
		if game:
			game.connect("item_picked", _picked)
	else:
		body_entered.connect(_entered)

func _picked(id: StringName) -> void:
	if id == &"panel_key" and not used:
		used = one_shot
		audio.call("play_at", "ring", Vector3(-1.1, 1.4, 3.5), 16.0)

func _entered(body: Node3D) -> void:
	if used or not body.is_in_group("player"):
		return
	used = one_shot
	match name:
		&"Slam":
			audio.call("play_at", "yard_slam", Vector3(-2, 7, 3), 12.0)
		&"Burst":
			interior.get_node("Basement/Burst").hide()
			audio.call("play_at", "glass", global_position, 8.0)
		&"Shadow":
			audio.call("play_at", "omen", Vector3(-2.25, 13.5, 1.35), 8.0)
			actor = body
			var monster := get_node("../../Monster")
			shadow = monster.get_node("Model").duplicate() as Node3D
			add_child(shadow)
			shadow.global_position = Vector3(-2.25, 12.0, 1.35)
			shadow.rotation.y = -PI * 0.5
			set_physics_process(true)

func _physics_process(_delta: float) -> void:
	if not is_instance_valid(actor) or not actor.get("flashlight_on"):
		return
	var eye := actor.call("get_camera") as Camera3D
	var to := shadow.global_position + Vector3.UP * 1.4
	if eye and -eye.global_basis.z.dot(eye.global_position.direction_to(to)) >= cos(deg_to_rad(15.0)):
		var ray := PhysicsRayQueryParameters3D.create(eye.global_position, to, 1)
		if get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			shadow.queue_free()
			set_physics_process(false)
