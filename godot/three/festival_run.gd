extends "res://three/run_base.gd"
# Festival Square, rebuilt as a night run through the lantern festival.
# Snort's shockwave rolls two big drums onto their pads, which drops the
# barrier. A bass drum bounces you up onto the stage, the parade float rolls
# across the square on a timer, a second drum bounces you up to the
# balconies, and the festival gate waits at the end. The tiny wings reach a
# billboard above the square.

const RING := Vector3(0.3,0.0,-6.2)
const DRUM_FROM := [Vector3(-1.0,0.0,-8.4), Vector3(1.6,0.0,-8.4)]
const DRUM_TO := [Vector3(-1.0,0.0,-11.8), Vector3(1.6,0.0,-11.8)]
const BARRIER_Z := -14.0
const BASS := Vector3(0.6,0.0,-25.8)
const FLOAT_Z := -58.0
const BOOM := Vector3(0.6,0.0,-70.2)
const GATE_AT := Vector3(0.6,0.0,-106.5)
const VIOLET := Color("7a5ac8")
const PINK := Color("ff7ad9")
const GOLD := Color("ffd166")
const MINT := Color("54efcc")

var drums: Array[Node3D] = []
var docked := [false, false]
var rolled := 0.0
var barrier := Node3D.new()
var barrier_body := StaticBody3D.new()
var bass := Node3D.new()
var boom := Node3D.new()
var squash := [0.0, 0.0]
var float_cart := Node3D.new()
var float_wheels: Array[Node3D] = []
var lanterns: Array[Node3D] = []
var spot_beams: Array[Node3D] = []
var balloons: Array[Node3D] = []
var confetti: CPUParticles3D

func build_course():
	number = 4
	title = "Festival Square"
	theme_color = PINK
	tagline = "The lantern festival is on. Cross the square before the parade."
	instructions = "01    Snort (5) shockwaves the drums onto their pads.\n02    Bounce off the bass drum onto the stage.\n03    Let the parade float pass, then drum up to the balconies.\n04    Run the balconies to the festival gate.\nBonus    Tiny wings. Pigs can fly, fireworks permitting."
	labels = ["DRUM PADS","STAGE","PARADE","FESTIVAL GATE"]
	has_ball = false
	surface_kind = "deck"
	power_sound = ""
	path_top = Color("e6d6f2")
	path_board = Color("b9a0d8")
	path_side = Color("6a4a9a")
	path_trim = GOLD
	leg_color = Color("3d2a5e")
	walls = [Color("e07a9a"), Color("f2b45a"), VIOLET, Color("4ab0a0"), Color("e8866a"), Color("9a6ad8"), Color("5a8ad8")]
	roofs = [PINK, GOLD, MINT, Color("3d2a5e"), Color("ff9f5a")]
	lit_windows = 0.7
	lamp_color = Color("ffd8a0")
	street_color = Color("2a1a40")
	gate = GATE_AT
	keep_clear = [-6.0, BARRIER_Z, BASS.z, -28.6, -46.0, FLOAT_Z, BOOM.z, -87.3]
	begin_world("run_festival", false)
	seg(15.0, 4.0, 0.0, 0.0, 6.0)
	seg(1.8, -28.6, 0.0, 0.0, 5.6, 0.3)
	seg(-28.6, -46.0, 3.0, 3.0, 6.0, 0.6, 3.8, Color("c9a8ff"))
	seg(-46.0, -51.6, 3.0, 0.0, 5.0, 0.6)
	seg(-51.4, -72.6, 0.0, 0.0, 6.4, 0.6)
	seg(-72.6, -86.4, 3.4, 3.4, 4.6, 0.6, 4.2)
	seg(-88.2, -94.0, 3.4, 3.4, 4.2, 0.6, 4.2)
	seg(-94.0, -100.4, 3.4, 0.0, 4.2, 0.6)
	seg(-100.2, -112.0, 0.0, 0.0, 8.0, 0.6, 0.7, Color("f4e6ff"))
	for at: Vector3 in [Vector3(2.0,0,10.0), Vector3(-2.0,0,6.6), Vector3(-1.8,0,-19.0), Vector3(2.4,3.0,-40.0), Vector3(2.6,0,-63.0)]:
		crate(at, PINK)
	build_drums()
	build_barrier()
	build_stage()
	build_float()
	build_boom()
	build_bonus()
	build_exit()
	build_city(1313, 18.0, -118.0, func(z, side): return side < 0 and z < -64.0 and z > -86.0)
	build_festival_props()
	lamp_posts(12.0, -108.0)
	bunting([2.0, -16.0, -30.0, -44.0, -54.0, -66.0, -92.0, -103.0], [PINK, GOLD, MINT, Color("c48cff"), Color("ff9f5a")], 5.0)
	pots([Vector3(-2.8,0,12.5),Vector3(2.6,0,-2.0),Vector3(-2.6,3.0,-32.0),Vector3(3.0,0,-53.0),Vector3(2.4,3.4,-84.0),Vector3(-3.0,0,-104.0)],
		[PINK, GOLD, Color("ffffff"), MINT])
	birds([Vector3(2.2,0.25,-1.0), Vector3(-2.0,3.25,-44.0), Vector3(2.4,3.65,-91.0)])
	cheer(Vector3(-4.2,0.0,-109.0), ["Oynk","Penny","Nibbles"])
	steam([Vector3(-6.0,1.0,-20.0), Vector3(6.4,1.0,-56.0)], Color(1.0,0.9,0.8,0.25))
	for at in [Vector3(0,0,8.0),Vector3(1.4,0,-2.0),Vector3(0.6,3.0,-34.0),Vector3(0.6,3.0,-42.0),
			Vector3(0.6,3.4,-80.0),Vector3(-1.5,0,-104.0)]:
		city.pickup(at)
	for at: Vector3 in [Vector3(-1.4,3.0,-66.2), Vector3(-2.6,5.0,-70.0), Vector3(-3.6,6.8,-73.6)]:
		city.pickup(at - Vector3.UP*0.76)
	city.hide_fuse(Vector3(-4.0,6.8,-80.0))
	for part in [barrier, bass, boom, float_cart] + drums + lanterns + spot_beams + balloons:
		live(part)
	finish_world()

func _ready():
	super._ready()
	select_hero(4)
	hud.update_display()

# ---------------------------------------------------------------- drums + barrier

func festival_drum(parent: Node3D, radius: float, height: float, shell: Color) -> void:
	Chunky.place(parent, Chunky.barrel(radius,height,shell,shell.darkened(0.25),20), Vector3(0,height*0.5,0), paint)
	Chunky.place(parent, Chunky.barrel(radius*0.96,0.06,Color("fff6e8"),Color("fff6e8"),20), Vector3(0,height+0.03,0), paint)
	for y: float in [0.08, height-0.08]:
		Chunky.place(parent, Chunky.barrel(radius*1.05,0.12,GOLD,GOLD.darkened(0.2),20), Vector3(0,y,0), paint)
	for k in range(8):
		var a := k*TAU/8.0
		var rope := Chunky.place(parent, Chunky.rounded(Vector3(0.05,height*0.9,0.05),0.02,Color("fff6e8"),Color("fff6e8")), Vector3(cos(a)*radius*1.02,height*0.5,sin(a)*radius*1.02), paint)
		rope.rotation.z = 0.35 if k%2 else -0.35

func build_drums():
	for i in range(2):
		var d := Node3D.new()
		world.add_child(d)
		d.position = DRUM_FROM[i]
		festival_drum(d, 0.75, 1.3, Color("e05a6a") if i == 0 else Color("5a8ad8"))
		drums.append(d)
		var pad: Vector3 = DRUM_TO[i]
		city.rim(world, pad+Vector3.UP*0.04, 0.95, GOLD)
		Chunky.place(world, Chunky.barrel(0.9,0.06,Color("3d2a5e"),Color("3d2a5e"),20), pad+Vector3.UP*0.02, paint)
	city.rim(world, RING+Vector3.UP*0.05, 0.6, City.MINT)
	city.signboard(world, RING+Vector3(-2.0,0.5,0.2), "05   SNORT", 28, City.MINT)

func build_barrier():
	world.add_child(barrier)
	barrier.position = Vector3(0.3,0.0,BARRIER_Z)
	# A candy-striped festival barrier that drops into the ground.
	for i in range(7):
		var c := PINK if i%2 else Color("fff2f6")
		Chunky.place(barrier, Chunky.rounded(Vector3(0.78,1.6,0.34),0.14,c,c.darkened(0.15)), Vector3(-2.34+i*0.78,0.8,0), paint)
	city.signboard(barrier, Vector3(0,1.9,0.2), "DRUMS FIRST", 36, GOLD)
	for s: int in [-1,1]:
		Chunky.place(world, Chunky.rounded(Vector3(0.6,3.2,0.6),0.2,VIOLET,VIOLET.darkened(0.2)), Vector3(0.3+s*3.1,1.6,BARRIER_Z), paint)
		orb(world, Vector3(0.3+s*3.1,3.5,BARRIER_Z), 0.32, GOLD, 1.0)
	world.add_child(barrier_body)
	barrier_body.position = Vector3(0.3,1.2,BARRIER_Z)
	var hit := CollisionShape3D.new()
	hit.shape = BoxShape3D.new()
	hit.shape.size = Vector3(5.6,2.4,0.5)
	barrier_body.add_child(hit)

# ---------------------------------------------------------------- stage

func bounce_drum(node: Node3D, at: Vector3, shell: Color, label: String):
	world.add_child(node)
	node.position = at
	festival_drum(node, 1.2, 0.5, shell)
	var pad := StaticBody3D.new()
	world.add_child(pad)
	pad.position = at+Vector3.UP*0.2
	var hit := CollisionShape3D.new()
	hit.shape = CylinderShape3D.new()
	hit.shape.radius = 1.2
	hit.shape.height = 0.4
	pad.add_child(hit)
	city.rim(world, at+Vector3.UP*0.56, 1.3, GOLD)
	city.signboard(world, at+Vector3(0,1.0,1.5), label, 34, GOLD)

func build_stage():
	bounce_drum(bass, BASS, Color("e05a6a"), "BOOM")
	# The stage front: a pink skirt with gold trim and footlights.
	Chunky.place(world, Chunky.rounded(Vector3(6.4,2.6,0.3),0.12,Color("e05a9a"),Color("c04a8a")), Vector3(0.6,1.55,-28.5), paint)
	for y: float in [0.3, 2.85]:
		Chunky.place(world, Chunky.rounded(Vector3(6.6,0.22,0.4),0.08,GOLD,GOLD.darkened(0.2)), Vector3(0.6,y,-28.4), paint)
	for k in range(6):
		orb(world, Vector3(-1.9+k*1.0,2.7,-28.2), 0.12, [PINK,GOLD,MINT][k%3], 1.0)
	city.signboard(world, Vector3(0.6,2.2,-28.3), "LIVE  TONIGHT", 44, Color("fff6e8"))
	# The stage: a big shell with speakers, spotlights and a banner.
	var shell := Chunky.rounded(Vector3(12.0,7.0,1.2), 0.5, Color("3d2a5e"), Color("2a1a40"), Vector2.ZERO, 0.0, 0.02, 7)
	Chunky.place(world, shell, Vector3(0.6,6.2,-46.8), paint)
	var arch := Chunky.rounded(Vector3(13.0,1.0,1.6), 0.4, PINK, PINK.darkened(0.2))
	Chunky.place(world, arch, Vector3(0.6,9.9,-46.6), paint)
	city.signboard(world, Vector3(0.6,8.0,-46.1), "LANTERN  FESTIVAL", 72, GOLD)
	for s: int in [-1,1]:
		var spk := Chunky.rounded(Vector3(1.4,2.4,1.2),0.2,Color("2a1a40"),Color("1c1030"))
		Chunky.place(world, spk, Vector3(0.6+s*4.0,4.2,-44.6), paint)
		for y: float in [3.6, 4.7]:
			Chunky.place(world, Chunky.barrel(0.42,0.06,Color("5a4a7a"),Color("5a4a7a"),16), Vector3(0.6+s*4.0,y,-43.98), paint).rotation.x = PI/2
		var rig := Node3D.new()
		world.add_child(rig)
		rig.position = Vector3(0.6+s*3.2,9.0,-45.4)
		Chunky.place(rig, Chunky.barrel(0.3,0.6,Color("2a1a40"),Color("2a1a40"),12), Vector3.ZERO, paint)
		var cone := CylinderMesh.new()
		cone.top_radius = 0.25
		cone.bottom_radius = 2.0
		cone.height = 6.0
		cone.radial_segments = 14
		cone.rings = 1
		var beam := MeshInstance3D.new()
		beam.mesh = cone
		var m := soft(Color(1,1,1), 1.0)
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		var c := PINK if s < 0 else MINT
		m.albedo_color = Color(c.r, c.g, c.b, 0.16)
		beam.material_override = m
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rig.add_child(beam)
		beam.position = Vector3(0,-3.0,0)
		spot_beams.append(rig)

# ---------------------------------------------------------------- parade float

func build_float():
	world.add_child(float_cart)
	float_cart.position = Vector3(-30.0,0.0,FLOAT_Z)
	# A lantern float: a long cart with a giant paper pig-lantern on top.
	Chunky.place(float_cart, Chunky.rounded(Vector3(4.6,0.9,2.4),0.3,Color("fff2f6"),PINK), Vector3(0,0.75,0), paint)
	for i in range(4):
		Chunky.place(float_cart, Chunky.rounded(Vector3(0.9,0.2,2.5),0.08,GOLD,GOLD.darkened(0.2)), Vector3(-1.7+i*1.15,1.25,0), paint)
	var lantern := orb(float_cart, Vector3(0,2.6,0), 1.2, Color("ffb06a"), 0.7)
	lantern.scale = Vector3(1.2,0.95,1.0)
	for s: int in [-1,1]:
		orb(float_cart, Vector3(s*0.7,3.6,0.35), 0.32, Color("ffb06a"), 0.7)
		orb(float_cart, Vector3(0.55*s,2.45,1.15), 0.14, Color("3d2a5e"), 0.0)
	orb(float_cart, Vector3(0,2.2,1.25), 0.36, Color("ff9ab0"), 1.4)
	for s: int in [-1,1]:
		for e: int in [-1,1]:
			var w := Node3D.new()
			float_cart.add_child(w)
			w.position = Vector3(s*1.7,0.3,e*1.05)
			var wheel := Chunky.place(w, Chunky.barrel(0.32,0.2,Color("3d2a5e"),Color("2a1a40"),12), Vector3.ZERO, paint)
			wheel.rotation.x = PI/2
			float_wheels.append(w)
	for s: int in [-1,1]:
		Chunky.place(world, Chunky.rounded(Vector3(0.5,0.08,6.6),0.03,Color("fff2f6"),Color("fff2f6"), Vector2.ZERO, 0.0, 0.0, 1), Vector3(0.6,0.02,FLOAT_Z+s*1.9), paint)
	city.signboard(world, Vector3(3.6,2.8,FLOAT_Z+2.4), "PARADE", 34, City.RED)

func float_x() -> float:
	# The float rolls across in 3.4 s, then the square is clear for 3 s.
	var t := fmod(clock, 6.4)
	if t < 3.4: return -13.0 + t/3.4*28.0
	return 40.0

# ---------------------------------------------------------------- balcony drum + bonus

func build_boom():
	bounce_drum(boom, BOOM, Color("5a8ad8"), "BOOM")
	var front := Chunky.rounded(Vector3(9.0,4.4,1.2), 0.3, Color("e07a9a"), Color("c05a7a"), Vector2.ZERO, 0.0, 0.02, 13)
	Chunky.place(world, front, Vector3(0.6,1.1,-73.0), paint)
	city.signboard(world, Vector3(0.6,2.6,-72.35), "LANTERNS  &  SWEETS", 40, GOLD)
	for x: float in [-2.6, 3.8]:
		window(world, Vector3(x,1.1,-72.38), Vector2(1.4,1.2), true)

func build_bonus():
	seg(-76.6, -83.0, 6.8, 6.8, 3.6, -3.6, 0.9, Color("f4e6ff"))
	segs.pop_back()
	Chunky.place(world, Chunky.rounded(Vector3(0.6,6.8,0.6),0.16,Color("3d2a5e"),Color("3d2a5e")), Vector3(-3.9,3.2,-79.8), paint)
	billboard(Vector3(-3.6,9.4,-83.4), "WHEN PIGS FLY", "(fireworks permitting)", Color("fff6e8"), Color("e0337a"), GOLD)
	place_wings(Vector3(-1.6,0.0,-64.6))

func build_exit():
	finish_arch(GATE_AT, GOLD, PINK)
	# A pagoda-style festival gate with lanterns along its beam.
	for s: int in [-1,1]:
		Chunky.place(world, Chunky.rounded(Vector3(1.0,7.0,1.0),0.2,Color("e05a6a"),Color("c04a5a")), Vector3(0.6+s*5.0,3.5,-110.0), paint)
	Chunky.place(world, Chunky.rounded(Vector3(13.0,0.8,1.6),0.3,Color("3d2a5e"),Color("2a1a40"), Vector2(0.0,0.0), 0.0, 0.0, 9), Vector3(0.6,7.2,-110.0), paint)
	Chunky.place(world, Chunky.rounded(Vector3(14.0,0.6,2.2),0.3,GOLD,GOLD.darkened(0.2)), Vector3(0.6,7.9,-110.0), paint)
	city.signboard(world, Vector3(0.6,6.2,-109.1), "OYNKOPOLIS  LANTERN  FEST", 60, GOLD)
	for i in range(7):
		var l := Node3D.new()
		world.add_child(l)
		l.position = Vector3(-4.2+i*1.6,6.3,-109.4)
		orb(l, Vector3(0,-0.4,0), 0.36, [PINK, GOLD, MINT][i%3], 0.9)
		lanterns.append(l)

func build_festival_props():
	# Food stalls with striped roofs along the square.
	var stalls := [Vector3(-4.6,0,9.0), Vector3(4.8,0,-3.0), Vector3(-4.6,0,-20.0), Vector3(5.2,0,-56.0), Vector3(-5.0,0,-62.0), Vector3(-4.8,0,-103.0)]
	var i := 0
	for at: Vector3 in stalls:
		var st := Node3D.new()
		world.add_child(st)
		st.position = at
		var c: Color = [PINK, MINT, GOLD, Color("ff9f5a")][i%4]
		Chunky.place(st, Chunky.rounded(Vector3(2.4,1.0,1.4),0.14,Color("fff2f6"),Color("e0d0e8")), Vector3(0,0.5,0), paint)
		for k in range(4):
			var cc := c if k%2 == 0 else Color("fff6e8")
			Chunky.place(st, Chunky.rounded(Vector3(0.66,0.16,1.8),0.06,cc,cc.darkened(0.15)), Vector3(-0.99+k*0.66,2.2,0.1), paint).rotation.x = -0.2
		for s: int in [-1,1]:
			Chunky.place(st, Chunky.barrel(0.05,1.2,Color("3d2a5e"),Color("3d2a5e"),6), Vector3(s*1.1,1.6,0.6), paint)
		city.signboard(st, Vector3(0,0.55,0.72), ["SWEETS","SKEWERS","TEA","LANTERNS","SNACKS","GAMES"][i%6], 26, Color("3d2a5e"))
		i += 1
	# Paper lanterns strung high over the path, swaying.
	for z in range(6, -104, -6):
		if z < -60 and z > -88: continue
		# Keep them high above the camera, also where the path climbs.
		var top := maxf(path_height(z), maxf(path_height(z+6.0), path_height(z-3.0)))
		var l := Node3D.new()
		world.add_child(l)
		l.position = Vector3(path_x(z) + (1.2 if (z/6)%2 == 0 else -1.2), top + 7.4, z)
		var lan := orb(l, Vector3(0,-0.5,0), 0.34, [PINK, GOLD, MINT, Color("ff9f5a")][absi(z/6)%4], 0.9)
		lan.scale = Vector3(1.0,1.25,1.0)
		lanterns.append(l)
	# Balloons tied to the stalls, bobbing.
	for at: Vector3 in [Vector3(-3.4,0,10.0), Vector3(3.6,0,-2.4), Vector3(-3.6,3.0,-30.0), Vector3(4.0,0,-55.0), Vector3(3.4,3.4,-76.0), Vector3(-3.4,0,-100.0)]:
		var b := Node3D.new()
		world.add_child(b)
		b.position = at
		for k in range(3):
			var c: Color = [PINK, GOLD, MINT][k]
			orb(b, Vector3((k-1)*0.35, 2.6+k*0.25, 0), 0.3, c, 0.0)
			Chunky.place(b, Chunky.rounded(Vector3(0.02,2.4,0.02),0.01,Color("fff6e8"),Color("fff6e8"), Vector2.ZERO, 0.0, 0.0, 1), Vector3((k-1)*0.17, 1.2+k*0.12, 0), paint)
		balloons.append(b)
	# Confetti drifting over the square.
	confetti = CPUParticles3D.new()
	world.add_child(confetti)
	confetti.position = Vector3(0.6,9.0,-30.0)
	confetti.amount = 120
	confetti.lifetime = 6.0
	confetti.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	confetti.emission_box_extents = Vector3(6.0,0.5,40.0)
	confetti.gravity = Vector3(0,-0.6,0)
	confetti.direction = Vector3.DOWN
	confetti.spread = 40.0
	confetti.initial_velocity_min = 0.3
	confetti.initial_velocity_max = 0.8
	confetti.angular_velocity_min = -200.0
	confetti.angular_velocity_max = 200.0
	var q := QuadMesh.new()
	q.size = Vector2(0.12,0.08)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	q.material = m
	confetti.mesh = q
	var g := Gradient.new()
	g.set_color(0, PINK)
	g.add_point(0.33, GOLD)
	g.add_point(0.66, MINT)
	g.set_color(1, Color("c48cff"))
	confetti.color_initial_ramp = g
	# Crowds of pig fans watching the parade from the side.
	cheer(Vector3(5.2,0.0,-60.6), ["Truffle","Glitch"])

# ---------------------------------------------------------------- play

func after_action():
	super.after_action()
	if step == 0 and selected == 4 and rolled == 0.0 and hero.position.distance_to(RING) < 1.4:
		rolled = 0.001
		cues.cue("power")
		fx.fire(hero.position+Vector3.UP*0.5,26,3.0,true)

func tick_course(dt: float):
	super.tick_course(dt)
	if rolled > 0.0 and step == 0:
		rolled = minf(1.0, rolled + dt/0.8)
		for i in range(2):
			if not docked[i] and rolled >= 0.7 + i*0.3:
				docked[i] = true
				cues.cue("plate")
		if rolled >= 1.0:
			step = 1
			barrier_body.collision_layer = 0
			cues.cue("relay")
			save_at(Vector3(0.3,0.0,-15.6))
	var pos := hero.position
	surface_kind = "wood" if pos.y > 2.5 else "deck"
	if step == 1 and on_ground and pos.y > 2.7 and pos.z < -28.6 and pos.z > -46.0:
		step = 2
		save_at(Vector3(0.6,3.0,-30.4))
		cues.cue("relay")
	float_cart.position.x = float_x()

func after_move():
	super.after_move()
	var pos := hero.position
	if bounce_on(BASS, Vector2(1.2,1.2), 11.6):
		squash[0] = 1.0
	if bounce_on(BOOM, Vector2(1.2,1.2), 11.6):
		squash[1] = 1.0
	if step == 2 and on_ground and pos.y > 3.1 and pos.z < -72.6 and pos.z > -86.4 and absf(pos.x-0.6) < 3.0:
		step = 3
		save_at(Vector3(0.6,3.4,-74.6))
		cues.cue("relay")
	if absf(pos.z-FLOAT_Z) < 1.6 and absf(pos.x-float_x()) < 2.7 and pos.y < 2.0:
		die("Flattened by the parade float")

func target() -> Vector3:
	if step == 0: return RING
	if step == 1: return BASS
	if step == 2: return BOOM
	return city.exit_point

func hint() -> String:
	var flying := super.hint()
	if flying != "": return flying
	if step == 0:
		if hero.position.z > 0.0: return "Run into the square. Jump (J) the gap. Space breaks crates."
		if selected != 4: return "Switch to Snort (5) to shockwave the drums."
		return "Stand on the mint ring behind the drums and press Space."
	if step == 1:
		return "Jump onto the big drum to bounce up onto the stage."
	if step == 2:
		if hero.position.z > -55.0: return "Wait for the parade float to roll past, then cross."
		return "Jump onto the blue drum to bounce up to the balconies."
	return "Run the balconies and jump the gap to the festival gate."

func _process(delta):
	super._process(delta)
	if not is_inside_tree(): return
	var t := smooth_clock()
	if rolled > 0.0:
		var k := minf(rolled, 1.0)
		for i in range(2):
			var e := clampf(k/(0.7+i*0.3), 0.0, 1.0)
			e = 1.0 - pow(1.0-e, 3.0)
			drums[i].position = (DRUM_FROM[i] as Vector3).lerp(DRUM_TO[i], e)
			drums[i].rotation.y = e*PI*0.5
	barrier.position.y = lerpf(barrier.position.y, -2.6 if step >= 1 else 0.0, 1.0-exp(-4.0*delta))
	var nodes := [bass, boom]
	for i in range(2):
		squash[i] = maxf(0.0, squash[i]-delta*3.0)
		nodes[i].scale = Vector3(1.0+0.12*squash[i], 1.0-0.5*squash[i], 1.0+0.12*squash[i])
	var tf := fmod(t, 6.4)
	float_cart.position.x = -13.0 + tf/3.4*28.0 if tf < 3.4 else 40.0
	for w in float_wheels:
		w.rotation.z = -t*6.0
	for l in lanterns:
		l.rotation.z = 0.12*sin(t*1.6 + l.position.z*0.3)
	for i in range(spot_beams.size()):
		spot_beams[i].rotation.z = 0.5*sin(t*0.9 + i*PI)
		spot_beams[i].rotation.x = 0.35 + 0.2*sin(t*0.7 + i)
	for b in balloons:
		b.rotation.z = 0.08*sin(t*1.3 + b.position.z)
		b.rotation.x = 0.06*sin(t*1.1 + b.position.x)

func sound_patrols() -> Array:
	return [[float_cart, "loop_float", "honk"]]

func shot_spots() -> Array:
	return [
		["start", Vector3(0,0,13.0), 0.0, false],
		["drums", Vector3(0.3,0,-3.6), 0.0, false],
		["stage", Vector3(0.6,0,-20.6), 0.0, false, 1],
		["on-stage", Vector3(0.6,3.0,-31.0), 0.0, false, 2],
		["parade", Vector3(0.6,0,-53.2), 1.6, false, 2],
		["flight", Vector3(-2.6,5.4,-70.0), 0.0, true, 2],
		["billboard", Vector3(-3.6,6.8,-77.2), 0.0, true, 2],
		["balconies", Vector3(0.6,3.4,-75.6), 0.0, false, 3],
		["finish", Vector3(0.6,0,-103.5), 0.0, false, 3],
	]

func shot_state(n: int):
	step = n
	if n >= 1:
		rolled = 1.0
		docked = [true, true]
		barrier.position.y = -2.6
		barrier_body.collision_layer = 0
		for i in range(2): drums[i].position = DRUM_TO[i]

