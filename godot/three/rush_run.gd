extends "res://three/course.gd"
const RotorSpin = preload("res://three/rotor_spin.gd")
var rotor: SkeletonModifier3D

func select_hero(i: int):
	super.select_hero(i)
	rotor = RotorSpin.attach(hero, i)

func play_action():
	# Nibbles' tunnel dive has no tunnel here, so his propeller hat lifts him instead.
	if selected == 6 and level_started and not level_finished and respawn_delay <= 0:
		if anim.has_animation("Celebrate"):
			anim.speed_scale = 1.6
			anim.play("Celebrate", 0.08)
			action_time = 0.6
		if on_ground or walker.velocity.y < 2.0:
			walker.velocity.y = maxf(walker.velocity.y, 7.0)
			jumping = true
			on_ground = false
		if rotor: rotor.boost = 0.9
		cues.cue("flap")
		fx.fire(hero.position, 10, 1.4)
		after_action()
		return
	super.play_action()
# Morning Rush, rebuilt as a run into the screen: a rooftop path that bends,
# climbs and drops between chunky crooked buildings, seen from a low camera
# close behind the pig. Truffle's magnet still opens the way, a tram still
# crosses, and a pair of tiny wings lets any pig fly for a few seconds
# ("when pigs fly") up to a bonus roof. All shapes are built in code.
const Chunky = preload("res://three/chunky.gd")
const Wings = preload("res://three/wings.gd")

const BALL_HOME := Vector3(3.4,1.62,-15.6)
const PAD := Vector3(-1.6,1.2,-19.6)
const DOCK := Vector3(2.7,1.62,-21.6)
const CROSSING_Z := -36.0
const BOUNCE := Vector3(0.6,0.0,-60.8)
const SIGN_Z := -70.0
const GATE := Vector3(0.6,0.0,-101.5)

const CREAM := Color("f0b56a")
const BOARD := Color("d48f4a")
const TERRACOTTA := Color("b5503a")
const PLUM := Color("6a3f6e")
const MINTY := Color("5ee6c1")
const SKYBLUE := Color("7cc6ff")

var world := Node3D.new()
var paint := Chunky.painted()
var gloss := Chunky.painted(0.35)
# Far buildings, windows and roof clutter: same look, no shadows.
var paint_far := Chunky.painted()
var crates: Array = []
var bridge_pivot := Node3D.new()
var bridge_body := StaticBody3D.new()
var pulling := false
var tram := Node3D.new()
var tram_clock := 0.0
var bells: Array[StandardMaterial3D] = []
var gate_arms: Array[Node3D] = []
var awning: Node3D
var awning_squash := 0.0
var swing := Node3D.new()
var flowers: Array[Node3D] = []
var perched: Array[Node3D] = []
var flock: Array[Node3D] = []
var crowd: Array[Node3D] = []
var side_tram := Node3D.new()
var wings: Node3D
var wings_pickup := Node3D.new()
var fly_left := 0.0
var lamp_gate: Array[StandardMaterial3D] = []
var bulbs: Array[StandardMaterial3D] = []
var cam_height := 2.5
var saved_mid := false
var look

func build_course():
	number = 3
	title = "Morning Rush"
	theme_color = Color("ffca68")
	tagline = "Run the rooftops to the clock tower before the trams roll."
	instructions = "01    Truffle (6) pulls the gold weight onto its cradle.\n02    Cross the drawbridge and beat the tram.\n03    Bounce off the awning onto the roofs.\n04    Mind the swinging sign and reach the clock.\nBonus    Grab the tiny wings. Pigs can fly, briefly."
	labels = ["MAGNET","TRAM CROSSING","AWNING BOUNCE","CLOCK TOWER"]
	look = preload("res://three/level_look.gd").new().setup("run")
	add_child(look)
	city.configure(self,true)
	# Keep the city's logic pieces (marker, pickups, fuse, gate) but clear
	# its box scenery; this level builds its own.
	for c in city.get_children():
		if c != city.marker: c.queue_free()
	add_child(world)
	home = BALL_HOME
	build_path()
	build_magnet()
	build_bridge()
	build_crossing()
	build_awning()
	build_sign()
	build_bonus_roof()
	build_finish()
	build_city()
	build_life()
	for at in [Vector3(0,0,8.0),Vector3(-1.4,0,4.6),Vector3(1.6,0,-6.0),Vector3(0.6,1.2,-33.0),
			Vector3(0.6,3.2,-80.0),Vector3(-1.5,0,-98.0)]:
		city.pickup(at)
	city.hide_fuse(Vector3(-5.6,6.6,-67.6))
	city.finish_gate(GATE)
	for n in city.get_children():
		if n == city.marker or n == city.fuse: continue
		if n is MeshInstance3D and city.pickups.has(n): continue
		if n is GeometryInstance3D: n.visible = false
	wings = Wings.new()
	add_child(wings)
	wings.hide()
	for live in crates + [bridge_pivot, tram, awning, swing, side_tram, wings_pickup] + gate_arms + perched + flock + crowd:
		(live as Node).set_meta("live", true)
	for f in flowers: f.get_parent().set_meta("live", true)
	bake(world)
	var batches := {}
	collect(world, batches)
	for key in batches:
		var st: SurfaceTool = batches[key][0]
		var chunk := MeshInstance3D.new()
		chunk.mesh = st.commit()
		chunk.material_override = batches[key][1]
		if chunk.material_override == paint_far:
			chunk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(chunk)

# Thousands of static rounded pieces become a few big meshes, one per material
# and stretch of path, so the level draws in a few dozen calls.
func bake(_root: Node):
	pass

func collect(n: Node, batches: Dictionary):
	if n.has_meta("live"): return
	for c in n.get_children():
		collect(c, batches)
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		if (mi.material_override == paint or mi.material_override == gloss or mi.material_override == paint_far) and mi.mesh is ArrayMesh:
			var key := "%d:%d" % [mi.material_override.get_instance_id(), floori(mi.global_position.z/24.0)]
			if not batches.has(key):
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				batches[key] = [st, mi.material_override]
			(batches[key][0] as SurfaceTool).append_from(mi.mesh, 0, mi.global_transform)
			mi.mesh = null

# ---------------------------------------------------------------- path

func slab(top: Vector3, w: float, l: float, thick := 0.7, rise := 0.0, color := CREAM) -> StaticBody3D:
	var body := StaticBody3D.new()
	world.add_child(body)
	var angle := atan2(rise, l)
	var length := sqrt(l*l + rise*rise)
	# Flat slabs are placed by their centre; ramps by where they start.
	var center_z := top.z - l*0.5 if rise != 0.0 else top.z
	body.position = Vector3(top.x, top.y + rise*0.5, center_z) - Vector3(0, thick*0.5*cos(angle), -thick*0.5*sin(angle))
	body.rotation.x = angle
	var hit := CollisionShape3D.new()
	hit.shape = BoxShape3D.new()
	hit.shape.size = Vector3(w, thick, length)
	body.add_child(hit)
	var top_mesh := Chunky.rounded(Vector3(w, thick, length), 0.18, color, TERRACOTTA, Vector2.ZERO, 0.0, 0.012, int(top.z*10))
	Chunky.place(body, top_mesh, Vector3.ZERO, paint)
	# Painted boards across the path and a trim along both edges.
	var boards := []
	var count := int(length/0.9)
	for i in range(count):
		var z := -length*0.5 + (i+0.5)*length/count
		boards.append(Transform3D(Basis().scaled(Vector3(w-0.5, 0.05, 0.08)), Vector3(0, thick*0.5+0.005, z)))
	if boards.size() > 0:
		scatter(body, box(), soft(BOARD.darkened(0.18)), boards)
	for side: int in [-1,1]:
		var trim := Chunky.rounded(Vector3(0.22, 0.18, length-0.1), 0.07, Color("ffd166"), Color("e0a83a"))
		Chunky.place(body, trim, Vector3(side*(w*0.5-0.14), thick*0.5+0.06, 0), paint)
	# Chunky support legs into the street below.
	if rise == 0.0 and thick < 2.0:
		for side: int in [-1,1]:
			for z: float in [-length*0.35, length*0.35]:
				var leg := Chunky.rounded(Vector3(0.55, 8.0, 0.55), 0.14, PLUM, PLUM)
				Chunky.place(body, leg, Vector3(side*(w*0.5-0.55), -4.2, z), paint)
	return body

func lamp_posts():
	# Street lamps along the path edges give the run a rhythm and mark its sides.
	var z := 12.0
	var side := 1
	while z > -100.0:
		var y := path_height(z)
		var flat := absf(path_height(z+0.6) - path_height(z-0.6)) < 0.01
		var skip := absf(z-CROSSING_Z) < 3.0 or absf(z-SIGN_Z) < 2.5 or absf(z-BOUNCE.z) < 3.0 or (z < 4.2 and z > 1.4) or (z < -23.6 and z > -29.4) or (z < -74.8 and z > -77.8)
		if flat and not skip:
			var x := 0.6 + side*(path_half(z) + 0.05) if z < 3.9 else side*(path_half(z) + 0.05)
			if z < -4.0 and z > -12.6: x = 1.6 + side*1.75
			if z <= 3.9 and z > -4.0: x = side*1.75
			Chunky.place(world, Chunky.barrel(0.09,2.6,PLUM,PLUM,10), Vector3(x,y+1.3,z), paint)
			Chunky.place(world, Chunky.rounded(Vector3(0.3,0.16,0.3),0.07,PLUM,PLUM), Vector3(x,y+2.62,z), paint)
			var globe := orb(world, Vector3(x,y+2.86,z), 0.17, Color("ffe6a8"), 1.6)
			globe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		z -= 7.0
		side = -side

func bunting():
	var colors := [Color("ff6f91"),Color("ffd166"),Color("54c6ef"),Color("6fe3a6"),Color("b28dff")]
	for z: float in [-17.0, -33.0, -54.0, -81.0, -97.0]:
		var y := path_height(z) + 5.3
		var half := path_half(z) + 2.5
		var cx := 0.6 if z < 3.9 else 0.0
		var prev := Vector3.ZERO
		for i in range(13):
			var t := float(i)/12.0
			var at := Vector3(cx + lerpf(-half, half, t), y - 0.7*(1.0-pow(2.0*t-1.0,2.0)), z)
			if i > 0:
				var d := at - prev
				var cord := Chunky.rounded(Vector3(d.length(),0.03,0.03),0.01,Color("3a3550"),Color("3a3550"))
				var c := Chunky.place(world, cord, (at+prev)*0.5, paint)
				c.rotation.z = atan2(d.y, d.x)
				var flag := Chunky.rounded(Vector3(0.34,0.42,0.03),0.04,colors[i%5],colors[i%5])
				var f := Chunky.place(world, flag, (at+prev)*0.5 - Vector3.UP*0.24, paint)
				f.rotation.z = PI*0.25
			prev = at

func build_path():
	lamp_posts()
	bunting()
	slab(Vector3(0,0,9.4), 5.6, 11.0)
	slab(Vector3(0,0,-1.2), 3.4, 5.8)
	slab(Vector3(1.6,0,-6.1), 3.4, 5.0)
	slab(Vector3(1.6,0,-8.6), 3.4, 4.0, 0.7, 1.2)
	slab(Vector3(0.6,1.2,-18.3), 7.0, 11.4, 0.7, 0.0, Color("f5c27c"))
	slab(Vector3(0.6,1.2,-36.0), 3.8, 14.0)
	slab(Vector3(0.6,1.2,-43.0), 3.8, 4.2, 0.7, -1.2)
	slab(Vector3(0.6,0,-55.0), 5.0, 16.0)
	slab(Vector3(0.6,3.2,-69.0), 4.6, 12.0, 4.0)
	slab(Vector3(0.6,3.2,-82.0), 4.2, 9.2, 4.0)
	slab(Vector3(0.6,3.2,-86.6), 4.2, 6.4, 0.7, -3.2)
	slab(Vector3(0.6,0,-99.0), 8.0, 12.0, 0.7, 0.0, Color("f5c27c"))
	# Wooden crates with a painted snout stamp: Space breaks them for energy.
	for at: Vector3 in [Vector3(1.7,0,10.4), Vector3(-1.9,0,7.0), Vector3(2.0,1.2,-14.0), Vector3(-1.2,0,-50.0)]:
		crate(at)

func crate(at: Vector3):
	var body := StaticBody3D.new()
	world.add_child(body)
	body.position = at + Vector3.UP*0.45
	var hit := CollisionShape3D.new()
	hit.shape = BoxShape3D.new()
	hit.shape.size = Vector3(0.9,0.9,0.9)
	body.add_child(hit)
	var wood := Chunky.rounded(Vector3(0.9,0.9,0.9), 0.1, Color("c98a4b"), Color("b0743c"), Vector2.ZERO, 0.0, 0.015, int(at.x*31))
	var shell := Chunky.place(body, wood, Vector3.ZERO, paint)
	for y: float in [-0.3, 0.3]:
		for side: int in [-1,1]:
			Chunky.place(shell, Chunky.rounded(Vector3(0.96,0.1,0.06),0.03,Color("7d4a2a"),Color("7d4a2a")), Vector3(0,y,side*0.46), paint)
			Chunky.place(shell, Chunky.rounded(Vector3(0.06,0.1,0.96),0.03,Color("7d4a2a"),Color("7d4a2a")), Vector3(side*0.46,y,0), paint)
	# The snout stamp: a pink disc with two nostrils, on the camera side.
	var snout := Chunky.place(shell, Chunky.barrel(0.17,0.04,Color("ff9fb5"),Color("ff9fb5"),16), Vector3(0,0,0.47), paint)
	snout.rotation.x = PI/2
	for s: int in [-1,1]:
		Chunky.place(shell, Chunky.barrel(0.04,0.05,Color("8a3550"),Color("8a3550"),8), Vector3(s*0.06,0,0.49), paint).rotation.x = PI/2
	crates.append(body)

# ---------------------------------------------------------------- magnet

func build_magnet():
	# Truffle's pad, a cradle for the weight, and a big horseshoe sign.
	city.rim(world, PAD+Vector3.UP*0.05, 0.62, City.MINT)
	var pad := Chunky.place(world, Chunky.barrel(0.6,0.08,MINTY,MINTY.darkened(0.3),24), PAD+Vector3.UP*0.04, paint)
	pad.name = "MagnetPad"
	city.signboard(world, PAD+Vector3(0,0.45,0.75), "06   TRUFFLE", 30, City.MINT)
	city.rim(world, DOCK+Vector3(0,-0.37,0), 0.55, City.GOLD)
	var cradle := Chunky.place(world, Chunky.barrel(0.55,0.12,Color("ffd166"),Color("d99a2b"),20), DOCK+Vector3(0,-0.36,0), paint)
	cradle.name = "Cradle"
	var post := Chunky.rounded(Vector3(0.35,3.4,0.35), 0.12, PLUM, PLUM)
	Chunky.place(world, post, Vector3(-3.6,2.9,-21.0), paint)
	var magnet := Node3D.new()
	world.add_child(magnet)
	magnet.position = Vector3(-3.6,4.8,-21.0)
	for s: int in [-1,1]:
		Chunky.place(magnet, Chunky.rounded(Vector3(0.36,1.1,0.36),0.12,Color("ff4d6d"),Color("d93355")), Vector3(s*0.42,0,0), paint)
		Chunky.place(magnet, Chunky.rounded(Vector3(0.38,0.3,0.38),0.08,Color("f2f2f2"),Color("cfcfcf")), Vector3(s*0.42,-0.66,0), paint)
	Chunky.place(magnet, Chunky.rounded(Vector3(1.2,0.36,0.36),0.14,Color("ff4d6d"),Color("d93355")), Vector3(0,0.55,0), paint)
	magnet.set_meta("spin", true)
	perched.append(magnet)

func build_bridge():
	# A drawbridge over the gap after the plaza; it lowers once the weight docks.
	world.add_child(bridge_pivot)
	bridge_pivot.position = Vector3(0.6,1.2,-24.0)
	bridge_pivot.rotation.x = PI*0.48
	var deck := Chunky.rounded(Vector3(3.4,0.3,5.2), 0.1, Color("c98a4b"), Color("a86a35"), Vector2.ZERO, 0.0, 0.01, 77)
	Chunky.place(bridge_pivot, deck, Vector3(0,-0.15,-2.6), paint)
	for i in range(6):
		Chunky.place(bridge_pivot, Chunky.rounded(Vector3(3.5,0.08,0.12),0.03,Color("7d4a2a"),Color("7d4a2a")), Vector3(0,0.02,-0.4-i*0.88), paint)
	for s: int in [-1,1]:
		var tower := Chunky.rounded(Vector3(0.5,2.4,0.5), 0.14, PLUM, PLUM)
		Chunky.place(world, tower, Vector3(0.6+s*2.05,2.4,-24.0), paint)
	world.add_child(bridge_body)
	bridge_body.position = Vector3(0.6,0.95,-26.6)
	var hit := CollisionShape3D.new()
	hit.shape = BoxShape3D.new()
	hit.shape.size = Vector3(3.4,0.5,5.2)
	bridge_body.add_child(hit)
	bridge_body.collision_layer = 0

# ---------------------------------------------------------------- tram

func build_crossing():
	# Rails across the path and a tram that crosses on a cycle.
	for x0: float in [-0.5, 0.5]:
		var rail := Chunky.rounded(Vector3(30,0.08,0.12),0.03,Color("8d93b0"),Color("5b6080"))
		Chunky.place(world, rail, Vector3(0.6,1.24,CROSSING_Z+x0), gloss)
	for s: int in [-1,1]:
		var arm := Node3D.new()
		world.add_child(arm)
		arm.position = Vector3(0.6+s*2.3,1.2,CROSSING_Z+1.4)
		Chunky.place(arm, Chunky.rounded(Vector3(0.24,1.6,0.24),0.08,Color("f2f2f2"),Color("c8c8d0")), Vector3(0,0.8,0), paint)
		var bar := Node3D.new()
		arm.add_child(bar)
		bar.position = Vector3(0,1.4,0)
		var stripe := Chunky.rounded(Vector3(2.0,0.14,0.1),0.05,Color("ff4d6d"),Color("ff4d6d"))
		Chunky.place(bar, stripe, Vector3(-s*1.0,0,0), paint)
		gate_arms.append(bar)
		var bell := Art_oval(arm, Vector3(0,1.75,0.15), 0.14, Color("ff455f"))
		bells.append(bell)
	world.add_child(tram)
	var body := Chunky.rounded(Vector3(5.2,2.2,2.3), 0.45, Color("ffd166"), Color("ffbf47"), Vector2.ZERO, 0.0, 0.0)
	Chunky.place(tram, body, Vector3(0,1.3,0), gloss)
	Chunky.place(tram, Chunky.rounded(Vector3(5.3,0.32,2.4),0.12,Color("ff4d6d"),Color("e0344f")), Vector3(0,0.75,0), paint)
	Chunky.place(tram, Chunky.rounded(Vector3(4.6,0.7,2.36),0.15,Color("bfe8ff"),Color("8fd0ff")), Vector3(0,1.7,0), gloss)
	Chunky.place(tram, Chunky.rounded(Vector3(4.2,0.25,1.6),0.1,Color("6a3f6e"),Color("6a3f6e")), Vector3(0,2.5,0), paint)
	for x: float in [-1.6,1.6]:
		for s: int in [-1,1]:
			var wheel := Chunky.place(tram, Chunky.barrel(0.3,0.2,Color("3a3550"),Color("3a3550"),12), Vector3(x,0.32,s*1.0), paint)
			wheel.rotation.x = PI/2
	tram.position = Vector3(-30,1.2,CROSSING_Z)
	city.signboard(world, Vector3(-2.2,3.3,CROSSING_Z+1.6), "TRAM XING", 30, City.RED)

# A low-poly glowing ball (lamps, bells, bulbs): one shared 80-triangle sphere.
var orb_mesh: SphereMesh
func orb(parent: Node3D, at: Vector3, r: float, color: Color, glow: float) -> MeshInstance3D:
	if orb_mesh == null:
		orb_mesh = SphereMesh.new()
		orb_mesh.radius = 1.0
		orb_mesh.height = 2.0
		orb_mesh.radial_segments = 10
		orb_mesh.rings = 5
	var m := MeshInstance3D.new()
	m.mesh = orb_mesh
	m.material_override = soft(color, glow)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	m.position = at
	m.scale = Vector3.ONE*r
	return m

func Art_oval(parent: Node3D, at: Vector3, r: float, color: Color) -> StandardMaterial3D:
	return orb(parent, at, r, color, 1.0).material_override

func tram_x() -> float:
	# 6.4 s cycle: bells ring for 1.6 s, the tram crosses in about 1.6 s, then a gap.
	var t := fmod(tram_clock, 6.4)
	if t < 2.0: return -30.0
	return lerpf(-16.0, 18.0, clampf((t-2.0)/2.2, 0.0, 1.0)) if t < 4.2 else 30.0

func bells_on() -> bool:
	var t := fmod(tram_clock, 6.4)
	return t > 0.6 and t < 4.4

# ---------------------------------------------------------------- awning + sign

func build_awning():
	# A striped shop awning sticks out of the wall below the roofs. Land on it to bounce.
	awning = Node3D.new()
	world.add_child(awning)
	awning.position = BOUNCE
	var cloth := Chunky.rounded(Vector3(3.2,0.32,2.4), 0.14, Color("ff6f91"), Color("e0506f"), Vector2.ZERO, 0.0, 0.0)
	Chunky.place(awning, cloth, Vector3(0,0.16,0), paint)
	for i in range(4):
		Chunky.place(awning, Chunky.rounded(Vector3(0.42,0.34,2.42),0.12,Color("fff3e0"),Color("f0dcc0")), Vector3(-1.2+i*0.8,0.17,0), paint)
	var pad := StaticBody3D.new()
	world.add_child(pad)
	pad.position = BOUNCE+Vector3.UP*0.18
	var hit := CollisionShape3D.new()
	hit.shape = BoxShape3D.new()
	hit.shape.size = Vector3(3.2,0.36,2.4)
	pad.add_child(hit)
	city.rim(world, BOUNCE+Vector3.UP*0.38, 1.1, City.GOLD)
	city.signboard(world, BOUNCE+Vector3(0,1.6,0.6), "BOUNCE", 34, City.GOLD)
	# The wall of the building the roofs sit on.
	var wall := Chunky.rounded(Vector3(9.0,4.2,1.2), 0.3, Color("ffb38a"), Color("ff9a7a"), Vector2.ZERO, 0.0, 0.02, 9)
	Chunky.place(world, wall, Vector3(0.6,1.0,-63.4), paint)
	for x: float in [-2.6, 3.8]:
		for y: float in [0.4, 2.0]:
			window(world, Vector3(x,y,-62.78), Vector2(1.2,1.0))

func build_sign():
	# A sign swinging on a gantry across the roof. Wait for it to pass.
	for s: int in [-1,1]:
		Chunky.place(world, Chunky.rounded(Vector3(0.35,3.6,0.35),0.12,PLUM,PLUM), Vector3(0.6+s*2.6,5.0,SIGN_Z), paint)
	Chunky.place(world, Chunky.rounded(Vector3(5.6,0.35,0.4),0.14,PLUM,PLUM), Vector3(0.6,6.8,SIGN_Z), paint)
	world.add_child(swing)
	swing.position = Vector3(0.6,6.7,SIGN_Z)
	for s: int in [-1,1]:
		Chunky.place(swing, Chunky.rounded(Vector3(0.06,1.9,0.06),0.02,Color("3a3550"),Color("3a3550")), Vector3(s*0.8,-0.95,0), paint)
	var board := Chunky.rounded(Vector3(2.4,1.0,0.22), 0.12, Color("54c6ef"), Color("3aa0d0"))
	Chunky.place(swing, board, Vector3(0,-2.4,0), paint)
	var text := city.signboard(swing, Vector3(0,-2.4,0.14), "HOT BUNS", 34, City.MILK)
	text.name = "SignText"

# ---------------------------------------------------------------- bonus

func build_bonus_roof():
	# Up where only a winged pig gets: a little roof garden, the fuse and the billboard.
	slab(Vector3(-5.6,6.6,-67.0), 4.0, 6.4, 0.9, 0.0, Color("c9f2c7"))
	var post := Chunky.rounded(Vector3(0.6,6.6,0.6), 0.16, PLUM, PLUM)
	Chunky.place(world, post, Vector3(-5.6,3.0,-67.0), paint)
	var board := Chunky.rounded(Vector3(6.2,2.4,0.4), 0.3, Color("fff3e0"), Color("f0dcc0"), Vector2(0.0,0.0), 0.0, 0.02, 4)
	Chunky.place(world, board, Vector3(-5.6,9.2,-70.4), paint)
	Chunky.place(world, Chunky.rounded(Vector3(6.6,2.8,0.3),0.34,Color("ff6f91"),Color("e0506f")), Vector3(-5.6,9.2,-70.62), paint)
	city.signboard(world, Vector3(-5.6,9.55,-70.15), "WHEN PIGS FLY", 64, Color("ff4d8a"))
	city.signboard(world, Vector3(-5.6,8.6,-70.15), "(today, apparently)", 34, Color("6a3f6e"))
	for i in range(9):
		var bulb := orb(world, Vector3(-8.5+i*0.72,10.5,-70.15), 0.08, Color("ffd166"), 2.5)
		bulbs.append(bulb.material_override)
	for at: Vector3 in [Vector3(-2.6,4.4,-57.0), Vector3(-3.8,5.8,-60.5), Vector3(-4.8,7.0,-63.4)]:
		city.pickup(at - Vector3.UP*0.76)
	# The wings power-up, hovering over the path before the awning.
	world.add_child(wings_pickup)
	wings_pickup.position = Vector3(-1.4,1.1,-53.0)
	var preview := Wings.new()
	wings_pickup.add_child(preview)
	preview.scale = Vector3.ONE*1.6
	city.rim(wings_pickup, Vector3(0,-1.0,0), 0.7, Color("ff9fff"))
	city.signboard(world, Vector3(-1.4,2.3,-53.0), "WINGS?", 30, Color("ff9fff"))

# ---------------------------------------------------------------- finish

func build_finish():
	# Clock tower plaza: a rounded arch gate and a crooked tower.
	for s: int in [-1,1]:
		var pillar := Chunky.rounded(Vector3(0.7,3.6,0.7), 0.2, Color("ffd166"), Color("e0a83a"))
		Chunky.place(world, pillar, GATE+Vector3(s*1.8,1.8,0), paint)
		var lamp := orb(world, GATE+Vector3(s*1.8,3.85,0), 0.22, City.RED, 1.5)
		lamp_gate.append(lamp.material_override)
	Chunky.place(world, Chunky.rounded(Vector3(4.6,0.7,0.8),0.3,Color("ff6f91"),Color("e0506f")), GATE+Vector3(0,3.6,0), paint)
	var tower := Chunky.rounded(Vector3(4.2,14.0,3.6), 0.5, Color("ffc9a8"), Color("f2a98a"), Vector2(0.6,0.0), 0.12, 0.05, 12)
	Chunky.place(world, tower, Vector3(0.6,7.0,-108.5), paint)
	var face := Chunky.place(world, Chunky.barrel(1.5,0.3,Color("fff8e8"),Color("ffd166"),32), Vector3(1.1,10.8,-106.5), paint)
	face.rotation.x = PI/2
	for i in range(12):
		var a := TAU*i/12.0
		Chunky.place(world, Chunky.rounded(Vector3(0.1,0.28,0.06),0.02,PLUM,PLUM), Vector3(1.1+sin(a)*1.2,10.8+cos(a)*1.2,-106.32), paint).rotation.z = -a
	var hand := Node3D.new()
	world.add_child(hand)
	hand.position = Vector3(1.1,10.8,-106.28)
	Chunky.place(hand, Chunky.rounded(Vector3(0.1,1.0,0.05),0.02,Color("d93355"),Color("d93355")), Vector3(0,0.45,0), paint)
	hand.set_meta("hand", true)
	perched.append(hand)
	var roof := Chunky.rounded(Vector3(4.8,1.2,4.2), 0.4, Color("ff6f91"), Color("e0506f"), Vector2.ZERO, 0.35)
	Chunky.place(world, roof, Vector3(1.2,14.4,-108.5), paint)

# ---------------------------------------------------------------- city

func window(parent: Node3D, at: Vector3, size: Vector2, lit := false):
	var frame := Chunky.rounded(Vector3(size.x+0.18, size.y+0.18, 0.14), 0.06, Color("fff3e0"), Color("fff3e0"), Vector2.ZERO, 0.0, 0.0, 1, -1, [Vector3.BACK*-1])
	Chunky.place(parent, frame, at, paint_far)
	var glass_color := Color("ffd88a") if lit else Color("8fc9ff")
	var glass := Chunky.rounded(Vector3(size.x, size.y, 0.16), 0.05, glass_color, glass_color, Vector2.ZERO, 0.0, 0.0, 1, -1, [Vector3.FORWARD])
	var g := Chunky.place(parent, glass, at+Vector3(0,0,0.02), gloss)
	if lit:
		g.material_override = soft(glass_color, 0.8)
	Chunky.place(parent, Chunky.rounded(Vector3(size.x+0.3,0.12,0.3),0.04,Color("fff3e0"),Color("e8d6bc"), Vector2.ZERO, 0.0, 0.0, 1, -1, [Vector3.FORWARD]), at+Vector3(0,-size.y*0.5-0.1,0.08), paint_far)

func build_city():
	var rng := RandomNumberGenerator.new()
	rng.seed = 1977
	var walls := [Color("ff9466"),Color("ffc56b"),Color("5fcfa8"),Color("ff7f86"),Color("9d7fe0"),Color("ffe070"),Color("5cc3f0")]
	var roofs := [Color("ff6f91"),Color("6a3f6e"),Color("2bb3a3"),Color("ff9f43"),Color("5c7cfa")]
	# Near row: buildings whose roofs sit just below the path, so the path reads as rooftops.
	var z := 16.0
	while z > -112.0:
		var depth := rng.randf_range(4.5, 7.5)
		for side: int in [-1,1]:
			var width := rng.randf_range(3.8,5.2)
			var gap := path_half(z) + rng.randf_range(1.1, 2.2)
			var near_x := 0.6 + side*(gap + width*0.5)
			var skip := side < 0 and z < -54.0 and z > -75.0
			var h := rng.randf_range(5.0, 11.0)
			var top_y := path_height(z) - rng.randf_range(1.2, 3.4) if rng.randf() < 0.75 else path_height(z) + rng.randf_range(1.0, 3.0)
			if not skip: house(Vector3(near_x, top_y - h*0.5, z - depth*0.5), Vector3(width, h, depth),
				walls[rng.randi()%walls.size()], roofs[rng.randi()%roofs.size()], rng, side)
			# Mid row, taller and leaning.
			var mh := rng.randf_range(12.0, 22.0)
			house(Vector3(side*rng.randf_range(15.5,19.0)+0.6, path_height(z) - 8.0 + mh*0.5, z - depth*0.5), Vector3(rng.randf_range(4.5,6.5), mh, depth*0.9),
				walls[rng.randi()%walls.size()].darkened(0.08), roofs[rng.randi()%roofs.size()], rng, side, true)
		z -= depth + rng.randf_range(0.3, 1.2)
	# The street far below.
	var street := Chunky.rounded(Vector3(9.0,0.4,140.0), 0.1, Color("4a4a6a"), Color("3a3a55"))
	Chunky.place(world, street, Vector3(0.6,-8.2,-45.0), paint)
	for i in range(28):
		Chunky.place(world, Chunky.rounded(Vector3(0.18,0.05,1.6),0.02,Color("ffd166"),Color("ffd166")), Vector3(0.6,-7.97,14.0-i*4.6), paint)

func path_half(z: float) -> float:
	if z > 3.9: return 2.8
	if z < -12.6 and z > -24.0: return 3.5
	if z < -93.0: return 4.0
	if z < -47.0 and z > -63.0: return 2.5
	return 2.3

func path_height(z: float) -> float:
	if z > -8.6: return 0.0
	if z > -12.6: return lerpf(0.0, 1.2, (-8.6-z)/4.0)
	if z > -43.0: return 1.2
	if z > -47.2: return lerpf(1.2, 0.0, (-43.0-z)/4.2)
	if z > -63.0: return 0.0
	if z > -86.6: return 3.2
	if z > -93.0: return lerpf(3.2, 0.0, (-86.6-z)/6.4)
	return 0.0

func house(center: Vector3, size: Vector3, wall: Color, roof: Color, rng: RandomNumberGenerator, side: int, far := false):
	var lean := Vector2(rng.randf_range(-0.35,0.35), rng.randf_range(-0.2,0.2))
	# Nobody sees a building's underside or the side facing away from the path.
	var hidden := [Vector3.DOWN, Vector3(side,0,0)]
	var mesh := Chunky.rounded(size, 0.35, wall.lightened(0.1), wall, lean, rng.randf_range(0.0,0.08), 0.0 if far else 0.04, rng.randi(), 0, hidden)
	var node := Chunky.place(world, mesh, center, paint_far if far else paint)
	var mat: StandardMaterial3D = paint_far if far else paint
	# Clutter on roofs that sit below the path: vents, AC units, tanks, planters.
	var roof_y := size.y*0.5 + 0.55
	if center.y + size.y*0.5 < path_height(center.z + size.z*0.5) - 0.5:
		for k in range(rng.randi_range(2,4)):
			var at := Vector3(lean.x + rng.randf_range(-size.x*0.3,size.x*0.3), roof_y, lean.y + rng.randf_range(-size.z*0.3,size.z*0.3))
			match rng.randi()%4:
				0: Chunky.place(node, Chunky.rounded(Vector3(0.9,0.6,0.7),0.12,Color("dfe4f0"),Color("b8bfd2")), at+Vector3.UP*0.3, paint_far)
				1: Chunky.place(node, Chunky.barrel(0.22,0.7,Color("9aa3bd"),Color("7f88a3"),10), at+Vector3.UP*0.35, paint_far)
				2: Chunky.place(node, Chunky.barrel(0.55,1.2,Color("c98a4b"),Color("a86a35"),12), at+Vector3.UP*0.6, paint_far)
				_:
					Chunky.place(node, Chunky.rounded(Vector3(1.1,0.35,0.6),0.1,Color("b5503a"),Color("a04634")), at+Vector3.UP*0.18, paint_far)
					Chunky.place(node, Chunky.rounded(Vector3(0.95,0.4,0.45),0.18,Color("5cc97a"),Color("3fae6a")), at+Vector3.UP*0.5, paint_far)
	# A thick overhanging roof cap and a chimney.
	var cap := Chunky.rounded(Vector3(size.x+0.6, 0.7, size.z+0.6), 0.3, roof, roof.darkened(0.15), Vector2.ZERO, 0.08, 0.0, rng.randi(), 0 if far else 1, [Vector3.DOWN])
	Chunky.place(node, cap, Vector3(lean.x, size.y*0.5+0.2, lean.y), mat)
	if rng.randf() < 0.6:
		var ch := Chunky.rounded(Vector3(0.6,1.4,0.6),0.12,Color("c96a4a"),Color("a85a3e"),Vector2(rng.randf_range(-0.1,0.1),0))
		Chunky.place(node, ch, Vector3(lean.x+rng.randf_range(-1,1), size.y*0.5+1.0, lean.y+rng.randf_range(-1,1)), mat)
	# Windows on the face toward the path.
	var face_x := -side*(size.x*0.5+0.02)
	var rows := int(size.y/2.2)
	for r in range(rows):
		for c in range(int(size.z/2.2)):
			if rng.randf() < 0.75:
				var wz := -size.z*0.5 + 1.1 + c*2.2
				var wy := -size.y*0.5 + 1.4 + r*2.2
				var t := (wy + size.y*0.5)/size.y
				var w := Node3D.new()
				node.add_child(w)
				w.position = Vector3(face_x + lean.x*t, wy, wz + lean.y*t)
				w.rotation.y = -side*PI/2
				window(w, Vector3.ZERO, Vector2(0.9,1.1), rng.randf() < 0.25)
	# Front-facing windows for the far end of each building.
	if rng.randf() < 0.5:
		var f := Node3D.new()
		node.add_child(f)
		f.position = Vector3(lean.x*0.7, size.y*0.2, size.z*0.5+0.02+lean.y*0.7)
		window(f, Vector3.ZERO, Vector2(1.2,1.2), rng.randf() < 0.3)

# ---------------------------------------------------------------- life

func build_life():
	# A tram on an elevated line beside the path, running back and forth.
	world.add_child(side_tram)
	for i in range(3):
		var car := Chunky.rounded(Vector3(2.1,1.8,4.4), 0.45, Color("54c6ef"), Color("3aa0d0"))
		Chunky.place(side_tram, car, Vector3(0,0,-i*4.6), gloss)
		Chunky.place(side_tram, Chunky.rounded(Vector3(2.16,0.6,3.6),0.15,Color("e8f7ff"),Color("bfe8ff")), Vector3(0,0.3,-i*4.6), gloss)
	var track := Chunky.rounded(Vector3(1.2,0.4,140.0), 0.12, PLUM, PLUM)
	Chunky.place(world, track, Vector3(10.4,1.0,-45.0), paint)
	side_tram.position = Vector3(10.4,2.1,0)
	# Flower pots along the path edges that sway when a pig runs by.
	var petals := [Color("ff6f91"),Color("ffd166"),Color("b28dff"),Color("ffffff")]
	var spots := [Vector3(-2.4,0,12.5),Vector3(2.4,0,3.2),Vector3(-1.2,0,-2.5),Vector3(3.0,0,-5.0),Vector3(-2.6,1.2,-15.0),
		Vector3(3.6,1.2,-19.0),Vector3(2.6,0,-48.0),Vector3(-1.6,3.2,-66.0),Vector3(2.4,3.2,-78.0),Vector3(-3.0,0,-96.0),Vector3(3.8,0,-97.0)]
	for i in range(spots.size()):
		var pot := Node3D.new()
		world.add_child(pot)
		pot.position = spots[i]
		Chunky.place(pot, Chunky.barrel(0.32,0.5,Color("d9714c"),Color("c25e3c")), Vector3(0,0.25,0), paint)
		var bush := Chunky.rounded(Vector3(0.62,0.55,0.62), 0.26, Color("5cc97a"), Color("3fae6a"))
		var leaf := Chunky.place(pot, bush, Vector3(0,0.72,0), paint)
		for k in range(4):
			var a := TAU*k/4.0 + i
			Chunky.place(leaf, Chunky.rounded(Vector3.ONE*0.13, 0.0, petals[(i+k)%4], petals[(i+k)%4]), Vector3(cos(a)*0.24,0.2,sin(a)*0.24), paint).rotation.y = a
		flowers.append(leaf)
	# Birds perched on the path rails take off when a pig gets close.
	for at: Vector3 in [Vector3(2.0,0.25,0.4), Vector3(-1.0,1.45,-30.0), Vector3(2.4,3.45,-74.0), Vector3(-0.8,0.25,-58.0)]:
		var bird := bird_mesh()
		world.add_child(bird)
		bird.position = at
		bird.set_meta("home", at)
		bird.set_meta("flying", 0.0)
		flock.append(bird)
	# Crew pigs cheering on a balcony by the finish.
	for i in range(3):
		var who: String = ["Oynk","Penny","Nibbles"][i]
		var fan: Node3D = load("res://art/%s.glb" % who).instantiate()
		world.add_child(fan)
		fan.position = Vector3(-4.2+i*0.9,0.0,-104.0+i*0.4)
		fan.rotation.y = 0.4 - i*0.15
		var player := fan.find_child("AnimationPlayer",true,false) as AnimationPlayer
		if player and player.has_animation("Idle"):
			player.get_animation("Idle").loop_mode = Animation.LOOP_LINEAR
			player.play("Idle")
			player.seek(i*0.37, true)
		fan.set_meta("phase", i*1.3)
		# The crew only matters near the finish; skip drawing them (and their
		# shadows) until the pig is close.
		for m in fan.find_children("*", "GeometryInstance3D", true, false):
			(m as GeometryInstance3D).visibility_range_end = 32.0
			(m as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		crowd.append(fan)
	# Steam from chimneys and street vents.
	steam([Vector3(-7.5,4.0,-12.0), Vector3(8.0,5.0,-40.0), Vector3(-7.0,6.0,-88.0), Vector3(0.6,-7.8,-30.0), Vector3(0.6,-7.8,-75.0)])

func bird_mesh() -> Node3D:
	var b := Node3D.new()
	Chunky.place(b, Chunky.rounded(Vector3(0.24,0.2,0.34),0.09,Color("f2f2f2"),Color("b8bccc")), Vector3(0,0.1,0), paint)
	Chunky.place(b, Chunky.rounded(Vector3(0.16,0.15,0.16),0.07,Color("f2f2f2"),Color("d0d4e0")), Vector3(0,0.24,0.16), paint)
	Chunky.place(b, Chunky.rounded(Vector3(0.05,0.04,0.1),0.015,Color("ffb347"),Color("ffb347")), Vector3(0,0.23,0.27), paint)
	for s: int in [-1,1]:
		var wing := Chunky.place(b, Chunky.rounded(Vector3(0.28,0.04,0.2),0.02,Color("d8dce8"),Color("b8bccc")), Vector3(s*0.16,0.14,0), paint)
		wing.name = "W%d" % (s+1)
	return b

func steam(spots: Array):
	for at in spots:
		var puff := CPUParticles3D.new()
		world.add_child(puff)
		puff.position = at
		puff.amount = 12
		puff.lifetime = 3.0
		puff.preprocess = 3.0
		puff.direction = Vector3.UP
		puff.spread = 10
		puff.gravity = Vector3(0.3,0.4,0)
		puff.initial_velocity_min = 0.6
		puff.initial_velocity_max = 1.1
		var grow := Curve.new()
		grow.add_point(Vector2(0,0.5))
		grow.add_point(Vector2(1,2.0))
		puff.scale_amount_curve = grow
		var fade := Gradient.new()
		fade.set_color(0, Color(1,1,1,0.35))
		fade.set_color(1, Color(1,1,1,0))
		puff.color_ramp = fade
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE*0.9
		var mat := StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.vertex_color_use_as_albedo = true
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		mat.albedo_texture = look.puff_texture() if look else null
		quad.material = mat
		puff.mesh = quad

# ---------------------------------------------------------------- helpers

func box() -> BoxMesh:
	var m := BoxMesh.new()
	m.size = Vector3.ONE
	return m

func soft(color: Color, energy := 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.75
	if energy > 0:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = energy
	return mat

func scatter(parent: Node3D, mesh: Mesh, mat: Material, spots: Array):
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = spots.size()
	for i in range(spots.size()):
		mm.set_instance_transform(i, spots[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = mat
	parent.add_child(node)

# ---------------------------------------------------------------- play

# The base movement keeps a pig inside an 18 m square. This course is longer,
# so each step is taken from a local origin and moved back afterwards.
func travel(dt: float):
	var origin := Vector3(hero.position.x, 0, hero.position.z)
	hero.position -= origin
	super.travel(dt)
	hero.position += origin

func request_jump():
	if fly_left > 0 and level_started and not level_finished and respawn_delay <= 0 and not on_ground:
		# A flap: tiny wings, big effort.
		walker.velocity.y = maxf(walker.velocity.y, 4.6)
		jumping = true
		cues.cue("jump")
		wings.flap()
		return
	super.request_jump()

func after_action():
	for c in crates:
		var body: StaticBody3D = c
		if body.visible and body.position.distance_to(hero.position+Vector3.UP*0.45) < 1.6:
			body.visible = false
			body.collision_layer = 0
			energy_tokens += 5
			fx.fire(body.position,16,1.9,true)
			cues.cue("pickup")
	if step == 0 and selected == 5 and hero.position.distance_to(PAD) < 1.1 and not pulling:
		pulling = true
		practice_ball.freeze = true
		cues.cue("power")
		fx.fire(hero.position,12,1.15,true)

func reset_mechanism():
	pulling = false

func recover_course():
	fly_left = 0.0
	wings.hide()
	if step == 0 and not pulling and practice_ball.position.distance_to(home) > 0.3:
		reset_ball()

func tick_course(dt: float):
	tram_clock += dt
	if pulling and step == 0:
		practice_ball.position = practice_ball.position.move_toward(DOCK, 4.5*dt)
		if practice_ball.position.distance_to(DOCK) < 0.02:
			lock_ball(DOCK)
			step = 1
			bridge_body.collision_layer = 1
			cues.cue("plate")
			save_at(Vector3(0.6,1.2,-22.6))
	if fly_left > 0:
		# Tiny wings slow the fall a lot and give a little lift.
		walker.velocity.y += 10.5*dt
		walker.velocity.y = maxf(walker.velocity.y, -2.4)
		fly_left = maxf(0.0, fly_left-dt)
		if fly_left == 0:
			wings.hide()
			tell("The wings gave up. Pigs, it turns out, are heavy.")

func after_move():
	var pos := hero.position
	# The tram.
	var tx := tram_x()
	if absf(pos.z-CROSSING_Z) < 1.35 and absf(pos.x-tx) < 2.7 and pos.y < 3.0:
		die("Flattened by the 8:15")
		return
	if step == 1 and on_ground and pos.z < -45.0 and not saved_mid:
		saved_mid = true
		step = 2
		save_at(Vector3(0.6,0,-49.0))
		cues.cue("relay")
	# The awning bounce.
	if on_ground and absf(pos.x-BOUNCE.x) < 1.6 and absf(pos.z-BOUNCE.z) < 1.25 and pos.y > 0.25 and pos.y < 0.6:
		walker.velocity.y = 11.6
		jumping = true
		on_ground = false
		awning_squash = 1.0
		cues.cue("jump")
		fx.fire(pos,10,1.6)
	if step == 2 and on_ground and pos.y > 2.9 and pos.z < -63.0 and pos.z > -80.0 and absf(pos.x-0.6) < 3.0:
		step = 3
		save_at(Vector3(0.6,3.2,-65.0))
		cues.cue("relay")
	# The swinging sign.
	var sign_x := swing.position.x + sin(swing.rotation.z)*2.4
	var sign_y := swing.position.y - cos(swing.rotation.z)*2.4
	if absf(pos.z-SIGN_Z) < 0.5 and absf(pos.x-sign_x) < 1.35 and pos.y+1.25 > sign_y-0.5 and pos.y < sign_y+0.5:
		die("Bonked by a bakery sign")
		return
	# The wings.
	if wings_pickup.visible and pos.distance_to(wings_pickup.position-Vector3.UP*0.6) < 1.2:
		wings_pickup.visible = false
		fly_left = 8.0
		wings.show()
		cues.cue("bonus")
		fx.fire(pos+Vector3.UP,20,2.2,true)
		tell("WHEN PIGS FLY   /   Tap Jump to flap")

func target() -> Vector3:
	if step == 0:
		if pulling: return DOCK
		return PAD if hero.position.z < -11.0 else Vector3(1.6,0.0,-9.0)
	if step == 1: return Vector3(0.6,1.2,-28.0) if hero.position.z > -28.0 else Vector3(0.6,0.0,-49.0)
	if step == 2: return BOUNCE
	return city.exit_point

func hint() -> String:
	if fly_left > 0: return "Flap with Jump (J). Fly up left to the billboard roof.   %d s" % ceili(fly_left)
	if step == 0:
		if hero.position.z > -11.0: return "Run the rooftops. Jump (J) the gaps. Space breaks crates."
		if selected != 5: return "Switch to Truffle (6) for the magnet."
		return "Stand on the mint pad and press Space to pull the weight."
	if step == 1:
		if hero.position.z > -24.0: return "The bridge is down. Cross it."
		return "Wait for the tram to pass, then cross the rails."
	if step == 2: return "Jump onto the striped awning to bounce up to the roofs."
	return "Time the swinging sign, then run down to the clock tower."

func frame(dt: float, snap: bool):
	# A low camera close behind the pig, looking ahead along the path.
	var pos := hero.position
	var flying := fly_left > 0
	var height := (3.6 if flying else 2.4)
	var back := (6.6 if flying else 4.9)
	var lead := Vector3(move_velocity.x*0.12, 0, minf(0.0, move_velocity.z)*0.25)
	camera_lead = lead if snap else camera_lead.lerp(lead, 1.0-exp(-3.0*dt))
	var floor_y := maxf(pos.y, path_height(pos.z)) if not flying else pos.y
	var dest := Vector3(pos.x*0.7 + 0.18, floor_y*0.85 + pos.y*0.15, pos.z) + camera_lead
	camera_goal = dest if snap else camera_goal.lerp(dest, 1.0-exp(-7.0*dt))
	cam_height = height if snap else lerpf(cam_height, height, 1.0-exp(-2.5*dt))
	camera.position = camera_goal + Vector3(0, cam_height, back)
	camera.look_at(camera_goal + Vector3(0, 0.9, -4.2))
	if not snap: camera.fov = lerpf(camera.fov, 64.0, 1.0-exp(-3.0*dt))

func _process(delta):
	super._process(delta)
	if not is_inside_tree(): return
	# Blend between physics steps so the tram and the sign move smoothly on
	# fast screens; the hit checks still use the physics-step values.
	var step_len := 1.0/float(Engine.physics_ticks_per_second)
	var t := tram_clock + Engine.get_physics_interpolation_fraction()*step_len
	var held := tram_clock
	tram_clock = t
	tram.position.x = tram_x()
	tram_clock = held
	var ring := bells_on() and fmod(t, 0.5) < 0.25
	for i in range(bells.size()):
		var lit := bells_on() and ((i == 0) == ring)
		bells[i].emission_energy_multiplier = 3.0 if lit else 0.2
	for arm in gate_arms:
		arm.rotation.z = lerp_angle(arm.rotation.z, 0.0 if bells_on() else (PI*0.45 if arm.get_parent().position.x > 0.6 else -PI*0.45), 1.0-exp(-6.0*delta))
	swing.rotation.z = 1.05*sin(t*1.5)
	awning_squash = maxf(0.0, awning_squash-delta*3.0)
	awning.scale = Vector3(1.0+0.15*awning_squash, 1.0-0.45*awning_squash, 1.0+0.15*awning_squash)
	side_tram.position.z = 10.0 - 120.0*(0.5+0.5*sin(t*0.12))
	wings_pickup.rotation.y = t*2.0
	wings_pickup.position.y = 1.1 + 0.15*sin(t*3.0)
	var opened := step == 3
	for m in lamp_gate:
		m.albedo_color = City.MINT if opened else City.RED
		m.emission = m.albedo_color
	for f in flowers:
		var d: float = f.global_position.distance_to(hero.position)
		var push := clampf(1.6-d, 0.0, 1.0)
		f.rotation.z = 0.08*sin(t*2.0+f.position.x) + 0.35*push*sin(t*14.0)
	for p in perched:
		if p.has_meta("spin"): p.rotation.y = 0.4*sin(t*0.8)
		if p.has_meta("hand"): p.rotation.z = -t*0.5
	for b in flock:
		var home_at: Vector3 = b.get_meta("home")
		var flying: float = b.get_meta("flying")
		if flying == 0.0 and b.position.distance_to(hero.position) < 2.6:
			flying = 0.001
		if flying > 0.0:
			flying += delta
			b.position = home_at + Vector3(flying*2.5, flying*3.0 + flying*flying*0.8, -flying*2.0)
			b.get_node("W0").rotation.z = 0.8*sin(t*30.0)
			b.get_node("W2").rotation.z = -0.8*sin(t*30.0)
			if flying > 6.0:
				flying = 0.0
				b.position = home_at
		b.set_meta("flying", flying)
	for i in range(crowd.size()):
		var fan := crowd[i]
		var ph: float = fan.get_meta("phase")
		fan.position.y = maxf(0.0, sin(t*5.0+ph))*0.25*(1.0 if level_started else 0.3)
	for i in range(bulbs.size()):
		bulbs[i].emission_energy_multiplier = 3.0 if (int(t*6.0)+i)%2 == 0 else 0.6
	bridge_pivot.rotation.x = lerpf(bridge_pivot.rotation.x, 0.0 if step >= 1 else PI*0.48, 1.0-exp(-3.0*delta))
	# Wings ride on whichever pig is current.
	if wings.visible and is_instance_valid(hero):
		wings.global_transform = hero.get_global_transform_interpolated()
		wings.tick(delta, on_ground)
