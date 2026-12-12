extends SceneTree
## Offline deterministic tile baker. Run with --headless --script res://world/bake_finishes.gd.
## Periodic fields are sampled on a 128-pixel grid, with no duplicated border pixels.
const SIZE := 128
const NAMES := ["plaster", "paint", "ceiling", "tile", "stone", "rust", "wood", "boards",
	"wallpaper", "concrete", "carpet", "glass", "enamel"]
var rng := RandomNumberGenerator.new()
var grid := PackedFloat32Array()
var layers: Dictionary = {}

func _initialize() -> void:
	rng.seed = 171998
	for i in SIZE * SIZE:
		grid.append(rng.randf() - 0.5)
	for id: String in NAMES:
		layers[id] = Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGB8)
	for y in SIZE:
		for x in SIZE:
			bake_pixel(x, y)
	for id: String in NAMES:
		var image: Image = layers[id]
		if image.save_png("res://art/textures/entry_%s.png" % id) != OK:
			quit(1)
			return
	print("Baked ", layers.size(), " interior textures.")
	quit()

func field(x: float, y: float, sx: int, sy: int, seed_offset: int) -> float:
	var u := x / sx
	var v := y / sy
	var left := floori(u)
	var top := floori(v)
	var right := posmod(left + 1, SIZE / sx)
	var bottom := posmod(top + 1, SIZE / sy)
	var a := smoothstep(0.0, 1.0, u - left)
	var b := smoothstep(0.0, 1.0, v - top)
	left = posmod(left, SIZE / sx)
	top = posmod(top, SIZE / sy)
	var shift := seed_offset * 137
	return lerpf(lerpf(grid[shift+top*SIZE+left],grid[shift+top*SIZE+right],a),
		lerpf(grid[shift+bottom*SIZE+left],grid[shift+bottom*SIZE+right],a),b)

func put(id: String, x: int, y: int, color: Color, gain: float) -> void:
	layers[id].set_pixel(x, y, Color(color.r * gain, color.g * gain, color.b * gain))

func bake_pixel(x: int, y: int) -> void:
	var grit := grid[y*SIZE+x]
	var cloud := field(x,y,32,32,1) + field(x,y,16,16,2)*0.52
	var mottle := field(x,y,8,8,3)*0.65 + field(x,y,4,4,4)*0.42 + field(x,y,2,2,5)*0.3
	var fleck := grit*0.17 + mottle*0.24
	var peel := mottle + cloud*0.42 + grit*0.21
	var leak := field(x,y,2,32,6) * maxf(0.0, cloud+0.18)
	var split := absf(field(x + mottle*4,y + grit*1.8,32,16,7))
	var crack := split < 0.009 and cloud < -0.04
	var worn := 1.0 + cloud*0.26 + fleck - maxf(0,leak)*0.9
	var lime := Color("bdb6a1")
	if peel > 0.37:
		lime = Color("787261") if peel > 0.42 else Color("e0d7bd")
	put("plaster",x,y,lime,worn * (0.5 if crack else 1.0))
	var paint := Color("396e61")
	if peel > 0.355:
		paint = Color("b4a989") if peel > 0.40 else Color("21362b")
	put("paint",x,y,paint,worn + grit*0.06)
	var stain := absf(cloud + 0.16*mottle)
	var ceiling := Color("bcb7a7").lerp(Color("796447"),smoothstep(0.31,0.5,stain))
	put("ceiling",x,y,ceiling,(0.95+fleck) * (0.52 if crack else 1.0))
	var chips := 0.38 if grit > 0.455 else (-0.34 if grit < -0.42 else 0.0)
	put("stone",x,y,Color("89837a"),worn + chips + grit*0.14)
	put("concrete",x,y,Color("6d695c"), (worn + chips*0.53) * (0.44 if crack else 1.0))
	var tile := Color("9a907b") if (x/32 + y/32)%2 == 0 else Color("777566")
	var edge := mini(x%32,y%32)
	if edge == 0 or (edge <= 3 and peel > 0.24):
		tile = Color("433e36")
	elif edge == 1:
		tile = Color("b1a38c")
	put("tile",x,y,tile,(worn + chips * 0.57) * (0.55 if crack else 1.0))
	var metal := Color("444748").lerp(Color("87462b"),smoothstep(0.1,0.31,peel))
	put("rust",x,y,metal,worn + grit*0.26)
	var enamel := Color("65736b") if peel < 0.3 else Color("693e2a")
	put("enamel",x,y,enamel,worn + grit*0.1)
	var grain := field(x+cloud*5.0,y,1,32,8) + field(x+cloud*2.0,y,4,64,9)*0.53
	put("wood",x,y,Color("845337"),worn+grain*0.43)
	var seam := x%16==0 or (y+(x/16)*31)%64==0
	put("boards",x,y,Color("77553e"),(worn+grain*0.45+grid[400+x/16]*0.34)*(0.39 if seam else 1.0))
	var dx := absf(float(x%16)-8)
	var dy := absf(float(y%32)-16)*0.5
	var motif := absf(dx+dy-6.0)<0.75 or dx+dy<2.5
	var paper := Color("897964") if motif else Color("b6a88a")
	put("wallpaper",x,y,paper,worn * (0.68 if x%64==0 else 1.0))
	var pattern := (absi(x-64)+absi(y-64))%28
	var rug := Color("70322d")
	if pattern < 3 or mini(mini(x,127-x),mini(y,127-y)) in [3,4,8]:
		rug = Color("bf9561")
	elif pattern < 9:
		rug = Color("412e35")
	put("carpet",x,y,rug,0.85+grit*0.36+fleck)
	put("glass",x,y,Color("536982"),0.92+cloud*0.48+leak+fleck*0.7)
