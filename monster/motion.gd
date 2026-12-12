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

func bind(model: Node3D) -> void:
	pelvis = model.get_node("Pelvis")
	spine = pelvis.get_node("Spine")
	head = spine.get_node("Skull")
	for side: String in ["L", "R"]:
		legs.append(pelvis.get_node("Thigh" + side))
		arms.append(spine.get_node("Arm" + side))
	var worn := ShaderMaterial.new()
	worn.shader = SURFACE
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		part.material_override = worn

func pose(delta: float, travel: float, running: bool, stalking: bool, caught: bool) -> void:
	clock += delta
	phase = fmod(phase + travel * PI / 0.79, TAU)
	move = move_toward(move, clampf(travel / maxf(delta,0.001) / 1.5, 0.0, 1.0), 6.0*delta)
	attack = move_toward(attack, 1.0 if running or caught else 0.0, 5.0*delta)
	creep = move_toward(creep, 1.0 if stalking else 0.0, 4.0*delta)
	var breath := sin(clock*1.85)
	var swing := sin(phase)*move
	var lunge := 0.17 if caught else 0.0
	pelvis.position.y = 0.99 - 0.03*absf(swing) - 0.035*creep
	pelvis.rotation.y = swing*0.10
	spine.rotation = Vector3(-0.125+0.109*attack-0.12*creep-lunge+0.018*breath,-0.20*swing,0.026*sin(clock)+0.037*swing)
	head.rotation = Vector3(-0.17 + 0.11*attack + 0.19*creep + 0.025*breath,
		0.1*swing + 0.064*sin(clock*0.73), -0.16+0.08*attack+0.04*sin(clock*2.4))
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var knee := move * (0.21+0.68*attack) * maxf(0.0,-side*cos(phase))
		var thigh := swing*side*(0.40+0.22*attack)+knee*0.5+0.11*creep
		legs[i].rotation.x = thigh
		var shin := legs[i].get_child(0) as Node3D
		shin.rotation.x = -knee-0.19*creep
		shin.get_child(0).rotation.x = -thigh-shin.rotation.x+0.3*knee
		arms[i].rotation = Vector3(0.11-swing*side*(0.29+0.16*attack)+attack*0.35+lunge*3.0,
			0.06*side,side*(0.028+attack*0.12))
		arms[i].get_child(0).rotation.x = 0.06+0.21*attack+0.04*breath
