extends RefCounted
## Local joint motion driven by actual travel, with a separate breathing cycle.
const SURFACE := preload("res://monster/patina.gdshader")
var pelvis: Node3D
var spine: Node3D
var head: Node3D
var legs: Array[Node3D] = []
var arms: Array[Node3D] = []
var phase := 0.0
var clock := 0.0
var move := 0.0
var attack := 0.0
var creep := 0.0
var look := 0.0
var jaw: Node3D
var caught_time := 0.0
var reach := 1.0
var sitting := 0.0
var peek := 0.0
var dazed := 0.0
var face_material := ShaderMaterial.new()

func bind(model: Node3D) -> void:
	pelvis = model.get_node("Pelvis")
	spine = pelvis.get_node("Spine")
	head = spine.get_node("Skull")
	jaw = head.get_node_or_null("Jaw")
	for side: String in ["L", "R"]:
		legs.append(pelvis.get_node("Thigh" + side))
		arms.append(spine.get_node("Arm" + side))
	var worn := ShaderMaterial.new()
	worn.shader = SURFACE
	face_material.shader = SURFACE
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		part.material_override = face_material if part == head or part == jaw else worn

func pose(delta: float, travel: float, running: bool, stalking: bool, caught: bool) -> void:
	clock += delta
	phase = fmod(phase + travel * PI / 0.79, TAU)
	move = move_toward(move, clampf(travel / maxf(delta,0.001) / 1.5, 0.0, 1.0), 6.0*delta)
	attack = move_toward(attack, 1.0 if running or caught else 0.0, 5.0*delta)
	creep = move_toward(creep, 1.0 if stalking else 0.0, 4.0*delta)
	var was_caught := caught_time > 0.0
	caught_time = caught_time + delta if caught else 0.0
	var breath := sin(clock * 1.85)
	var sway := (0.7 * sin(clock * 1.78) + 0.3 * sin(clock * 3.8)) * (1.0 - attack)
	var swing := sin(phase + (1.0 - attack) * 0.26 * cos(phase)) * move
	var snap := smoothstep(0.03, 0.23, caught_time)
	var lunge := 0.39 * snap * reach
	if caught or was_caught:
		face_material.set_shader_parameter("shock", snap * (0.86 + 0.14 * sin(26.0 * caught_time)))
	var twitch := sin(caught_time * 52.0) * exp(-caught_time * 3.0)
	pelvis.position.x = 0.023 * sway
	pelvis.position.y = 0.99 - (0.025 - 0.016 * attack) * absf(swing) - 0.035 * creep
	pelvis.rotation.y = swing * 0.10
	spine.rotation = Vector3(-0.17 + 0.15 * attack - 0.12 * creep - lunge + 0.018 * breath,
		-0.2 * swing, 0.095 * sway + 0.036 * swing)
	var idle := Vector3(-0.13 + 0.19 * creep + 0.032 * breath, 0.12 * swing + 0.22 * sin(clock * 0.73),
		-0.14 + 0.07 * sin(clock * 2.4))
	# Counter-rotate against the torso so the gaze barely bobs in a sprint.
	var fixed := Vector3(-0.035 + lunge * 0.61 + twitch * 0.13, 0.1 * swing, -spine.rotation.z - 0.055 - 0.21 * snap + twitch * 0.18)
	head.rotation = idle.lerp(fixed, attack)
	head.rotation.y += look
	pelvis.position.y -= 0.47 * sitting + 0.12 * peek
	spine.rotation.x -= 0.16 * sitting + 0.32 * peek
	head.rotation.x += 0.19 * sitting + 0.23 * peek
	spine.rotation.x -= 0.45 * dazed
	head.rotation.z += 0.28 * dazed
	head.rotation.x -= 0.32 * dazed
	look = move_toward(look, 0.0, delta * 3.0)
	if jaw:
		jaw.rotation.x = -0.014 * (1.0 + breath) - 0.024 * attack - 0.41 * snap + twitch * 0.09
		face_material.set_shader_parameter("jaw_angle", jaw.rotation.x)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var knee := move * (0.21+0.68*attack) * maxf(0.0,-side*cos(phase))
		var thigh := swing*side*(0.40+0.22*attack)+knee*0.5+0.11*creep
		thigh = lerpf(thigh, 1.53, sitting)
		legs[i].rotation.x = thigh
		var shin := legs[i].get_child(0) as Node3D
		shin.rotation.x = lerpf(-knee-0.19*creep, -1.53, sitting)
		shin.get_child(0).rotation.x = -thigh-shin.rotation.x+0.3*knee
		arms[i].rotation = Vector3(0.11-swing*side*(0.27-0.21*attack)+attack*0.12+lunge*3.0,
			0.06*side,side*(0.028+attack*0.12))
		arms[i].get_child(0).rotation.x = 0.06+0.21*attack+0.04*breath
		arms[i].rotation.x += 0.62 * sitting + 1.34 * peek
		arms[i].get_child(0).rotation.x += 0.88 * sitting
		arms[i].rotation.x = lerpf(arms[i].rotation.x, 1.12, dazed)
		arms[i].get_child(0).rotation.x = lerpf(arms[i].get_child(0).rotation.x, 1.86, dazed)
