extends "res://three/run_base.gd"
# Power Plant, rebuilt as a night run along the plant's catwalks. Glitch
# restarts the generator, which slides a bridge out over the first drop.
# Oynk kicks the core ball into its socket to lift the shutter. Then a
# floor that sparks on a beat, a spring up to the high catwalk, a patrol
# drone, and the exit yard. The tiny wings reach a billboard on a gantry.

const TERMINAL := Vector3(-1.9,1.5,-18.0)
const BALL_HOME := Vector3(0.6,1.92,-32.0)
const MARK := Vector3(0.6,1.5,-30.6)
const SOCKET := Vector3(0.6,1.92,-39.2)
const DOOR_Z := -41.4
const SPARK := Vector3(0.6,1.5,-50.0)
const SPRING := Vector3(0.6,0.0,-69.4)
const DRONE_Z := -79.0
const GATE_AT := Vector3(0.6,0.0,-106.5)
const STEEL := Color("8a9cc9")
const AMBER := Color("ffb43c")
const HOT := Color("ff4969")
const CYAN := Color("48f3d2")

var powered := false
var bridge := Node3D.new()
var bridge_body := StaticBody3D.new()
var kicked := 0.0
var door := Node3D.new()
var door_body := StaticBody3D.new()
var plates: Array[StandardMaterial3D] = []
var arcs: Array[Node3D] = []
var hot := false
var spark_clock := 0.0
var spring_pad := Node3D.new()
var spring_squash := 0.0
var drone := Node3D.new()
var coils: Array[StandardMaterial3D] = []
var turbines: Array[Node3D] = []
var beacons: Array[StandardMaterial3D] = []
var screen: Label3D

func build_course():
	number = 1
	title = "Power Plant"
	theme_color = Color("48f3d2")
	tagline = "Bring the night shift back online and get out through the yard."
	instructions = "01    Glitch (3) restarts the generator at the terminal.\n02    Oynk (1) kicks the core into its socket.\n03    Cross the sparking floor on the beat, then spring up.\n04    Dodge the drone and reach the exit yard.\nBonus    Tiny wings. Pigs can fly, power permitting."
	labels = ["GENERATOR","CORE SOCKET","SPARK FLOOR","EXIT YARD"]
	surface_kind = "metal"
	power_sound = "generator"
	path_top = STEEL
	path_board = Color("56668f")
	path_side = Color("3a4466")
	path_trim = AMBER
	leg_color = Color("2d3350")
	walls = [Color("8a5a52"),Color("5f6a80"),Color("9a6a48"),Color("4f7478"),Color("6e5a86"),Color("7c7268"),Color("a05a4a")]
	roofs = [Color("ff4969"),Color("ffb43c"),Color("3a3f52"),Color("5a4038"),Color("48f3d2"),Color("e0a04a")]
	lit_windows = 0.55
	lamp_color = Color("ffc46b")
	street_color = Color("23263d")
	gate = GATE_AT
	keep_clear = [-18.0, -26.5, -31.0, DOOR_Z, -48.0, -52.0, SPRING.z, DRONE_Z, -87.2]
	begin_world("run_plant", false)
	home = BALL_HOME
	seg(15.0, 4.0, 0.0, 0.0, 5.6)
	seg(1.8, -9.4, 0.0, 0.0, 3.6)
	seg(-9.0, -12.8, 0.0, 1.5, 3.6, 0.6)
	seg(-12.6, -24.0, 1.5, 1.5, 7.0, 0.6, 0.7, Color("9fb0d8"))
	seg(-29.0, -56.0, 1.5, 1.5, 4.0, 0.6)
	seg(-56.0, -60.2, 1.5, 0.0, 4.0, 0.6)
	seg(-60.0, -72.6, 0.0, 0.0, 5.0, 0.6)
	seg(-72.6, -86.4, 3.4, 3.4, 4.6, 0.6, 4.2)
	seg(-88.2, -94.0, 3.4, 3.4, 4.2, 0.6, 4.2)
	seg(-94.0, -100.4, 3.4, 0.0, 4.2, 0.6)
	seg(-100.2, -112.0, 0.0, 0.0, 8.0, 0.6, 0.7, Color("9fb0d8"))
	for at: Vector3 in [Vector3(1.7,0,10.4), Vector3(-1.9,0,7.0), Vector3(2.6,1.5,-14.0), Vector3(-1.3,0,-65.0)]:
		crate(at, CYAN)
	build_generator()
	build_bridge()
	build_socket()
	build_spark_floor()
	build_spring()
	build_drone()
	build_bonus()
	build_yard()
	build_city(2024, 18.0, -118.0, func(z, side): return side < 0 and z < -64.0 and z > -86.0)
	build_plant_props()
	lamp_posts(12.0, -108.0)
	bunting([-20.0, -64.0, -103.0], [AMBER, CYAN, Color("ff9fff"), Color("7a8cff")])
	pots([Vector3(-2.4,0,12.5),Vector3(2.0,0,-4.0),Vector3(3.6,1.5,-21.5),Vector3(2.4,0,-62.0),Vector3(2.4,3.4,-84.0),Vector3(-3.0,0,-104.0)],
		[AMBER, CYAN, Color("ff9fff"), Color("ffffff")])
	birds([Vector3(2.0,0.25,0.4), Vector3(-1.0,1.75,-46.0), Vector3(2.4,3.65,-90.0)])
	cheer(Vector3(-4.2,0.0,-109.0), ["Penny","Nibbles","Truffle"])
	steam([Vector3(-7.5,4.0,-12.0), Vector3(8.0,5.0,-40.0), Vector3(-7.0,6.0,-92.0), Vector3(0.6,-7.8,-30.0), Vector3(0.6,-7.8,-76.0)], Color(0.85,0.85,1.0,0.3))
	for at in [Vector3(0,0,8.0),Vector3(-1.2,0,-3.0),Vector3(2.4,1.5,-22.0),Vector3(0.6,1.5,-45.0),
			Vector3(0.6,3.4,-82.0),Vector3(-1.5,0,-104.0)]:
		city.pickup(at)
	for at: Vector3 in [Vector3(-2.4,3.6,-66.0), Vector3(-3.6,5.2,-70.0), Vector3(-3.6,6.8,-73.6)]:
		city.pickup(at - Vector3.UP*0.76)
	city.hide_fuse(Vector3(-4.0,6.8,-80.0))
	for part in [bridge, door, spring_pad, drone] + turbines + arcs:
		live(part)
	finish_world()

func _ready():
	super._ready()
	select_hero(2)
	hud.update_display()

# ---------------------------------------------------------------- generator

func build_generator():
	var term := Node3D.new()
	world.add_child(term)
	term.position = TERMINAL
	Chunky.place(term, Chunky.rounded(Vector3(1.1,1.5,0.8),0.18,Color("3a4466"),Color("2d3350")), Vector3(0,0.75,0), paint)
	Chunky.place(term, Chunky.rounded(Vector3(0.9,0.6,0.1),0.06,Color("101828"),Color("101828")), Vector3(0,1.1,0.42), gloss)
	screen = city.signboard(term, Vector3(0,1.12,0.5), "OFFLINE", 26, HOT)
	city.rim(world, TERMINAL+Vector3(0,0.05,1.2), 0.6, CYAN)
	Chunky.place(world, Chunky.barrel(0.58,0.08,CYAN,CYAN.darkened(0.3),24), TERMINAL+Vector3(0,0.04,1.2), paint)
	city.signboard(world, TERMINAL+Vector3(0,0.4,2.0), "03   GLITCH", 30, City.MINT)
	# The generator itself: a fat drum with a glowing core and cables.
	var gen := Node3D.new()
	world.add_child(gen)
	gen.position = Vector3(3.2,1.5,-18.6)
	Chunky.place(gen, Chunky.barrel(1.2,2.2,Color("56668f"),Color("3a4466"),20), Vector3(0,1.1,0), paint)
	for y: float in [0.5, 1.7]:
		Chunky.place(gen, Chunky.barrel(1.26,0.2,AMBER,AMBER.darkened(0.2),20), Vector3(0,y,0), paint)
	var core := orb(gen, Vector3(0,2.5,0), 0.45, HOT, 2.0)
	coils.append(core.material_override)

func build_bridge():
	world.add_child(bridge)
	bridge.position = Vector3(0.6,1.5,-24.0)
	var deck := Chunky.rounded(Vector3(3.6,0.3,5.2), 0.1, STEEL, Color("56668f"), Vector2.ZERO, 0.0, 0.0, 1)
	Chunky.place(bridge, deck, Vector3(0,-0.15,-2.6), gloss)
	for i in range(6):
		Chunky.place(bridge, Chunky.rounded(Vector3(3.7,0.08,0.12),0.03,AMBER,AMBER), Vector3(0,0.02,-0.4-i*0.88), paint)
	bridge.position = Vector3(0.6,1.2,-18.6)
	world.add_child(bridge_body)
	bridge_body.position = Vector3(0.6,1.25,-26.6)
	var hit := CollisionShape3D.new()
	hit.shape = BoxShape3D.new()
	hit.shape.size = Vector3(3.6,0.5,5.2)
	bridge_body.add_child(hit)
	bridge_body.collision_layer = 0

# ---------------------------------------------------------------- socket

func build_socket():
	city.rim(world, MARK+Vector3.UP*0.05, 0.5, City.MINT)
	city.signboard(world, MARK+Vector3(1.4,0.4,0.2), "01   OYNK", 28, City.MINT)
	city.arrows(MARK+Vector3(0,0,-0.8), 0.0, City.MINT)
	var cradle := Chunky.place(world, Chunky.barrel(0.55,0.14,AMBER,AMBER.darkened(0.3),20), SOCKET-Vector3(0,0.38,0), paint)
	cradle.name = "Socket"
	city.rim(world, SOCKET-Vector3(0,0.33,0), 0.6, City.GOLD)
	# The shutter: a heavy door in a frame across the catwalk.
	world.add_child(door)
	door.position = Vector3(0.6,1.5,DOOR_Z)
	for i in range(5):
		Chunky.place(door, Chunky.rounded(Vector3(3.8,0.46,0.3),0.12,Color("c84b4d") if i%2 else Color("e06a52"),Color("a83a40")), Vector3(0,0.3+i*0.48,0), paint)
	city.signboard(door, Vector3(0,1.6,0.2), "CORE  /  SOCKET", 34, City.MILK)
	for s: int in [-1,1]:
		Chunky.place(world, Chunky.rounded(Vector3(0.4,3.4,0.6),0.12,Color("2d3350"),Color("2d3350")), Vector3(0.6+s*2.15,3.2,DOOR_Z), paint)
	Chunky.place(world, Chunky.rounded(Vector3(4.7,0.5,0.7),0.16,AMBER,AMBER.darkened(0.2)), Vector3(0.6,4.9,DOOR_Z), paint)
	world.add_child(door_body)
	door_body.position = Vector3(0.6,2.7,DOOR_Z)
	var hit := CollisionShape3D.new()
	hit.shape = BoxShape3D.new()
	hit.shape.size = Vector3(4.0,2.4,0.4)
	door_body.add_child(hit)

# ---------------------------------------------------------------- sparks

func build_spark_floor():
	# Six plates that light mint (safe), gold (about to spark) and red (live).
	for i in range(6):
		var m := soft(City.MINT, 0.8)
		plates.append(m)
		var plate := MeshInstance3D.new()
		plate.mesh = Chunky.rounded(Vector3(3.4,0.06,0.6),0.02,Color.WHITE,Color.WHITE)
		plate.material_override = m
		world.add_child(plate)
		plate.position = Vector3(0.6,1.53,SPARK.z+1.75-i*0.7)
	for s: int in [-1,1]:
		var coil := Node3D.new()
		world.add_child(coil)
		coil.position = Vector3(0.6+s*2.4,1.5,SPARK.z)
		Chunky.place(coil, Chunky.barrel(0.18,1.6,Color("3a4466"),Color("2d3350"),10), Vector3(0,0.8,0), paint)
		for k in range(4):
			Chunky.place(coil, Chunky.barrel(0.26,0.1,AMBER,AMBER,12), Vector3(0,0.4+k*0.3,0), paint)
		coils.append(orb(coil, Vector3(0,1.8,0), 0.24, CYAN, 2.0).material_override)
	var arc := Node3D.new()
	world.add_child(arc)
	arc.position = Vector3(0.6,3.3,SPARK.z)
	for i in range(6):
		var bolt := MeshInstance3D.new()
		bolt.mesh = Chunky.rounded(Vector3(0.82,0.07,0.07),0.02,Color.WHITE,Color.WHITE)
		bolt.material_override = soft(Color("bff6ff"), 4.0)
		arc.add_child(bolt)
		bolt.position = Vector3(-2.0+i*0.8, 0, 0)
	arc.hide()
	arcs.append(arc)
	city.signboard(world, Vector3(-2.2,3.1,SPARK.z+2.6), "LIVE FLOOR", 30, City.RED)

func spark_state() -> int:
	# 3.6 s beat: 0 safe, 1 warning, 2 live.
	var t := fmod(spark_clock, 3.6)
	if t >= 2.3: return 2
	if t > 1.76: return 1
	return 0

# ---------------------------------------------------------------- spring + drone

func build_spring():
	world.add_child(spring_pad)
	spring_pad.position = SPRING
	var pad := StaticBody3D.new()
	world.add_child(pad)
	pad.position = SPRING+Vector3.UP*0.18
	var hit := CollisionShape3D.new()
	hit.shape = BoxShape3D.new()
	hit.shape.size = Vector3(2.6,0.36,2.2)
	pad.add_child(hit)
	Chunky.place(spring_pad, Chunky.rounded(Vector3(2.6,0.36,2.2),0.14,Color("48f3d2"),Color("2bb39a")), Vector3(0,0.18,0), paint)
	for s: int in [-1,1]:
		Chunky.place(spring_pad, Chunky.barrel(0.22,0.3,AMBER,AMBER,10), Vector3(s*0.9,0.4,0), paint)
	city.rim(world, SPRING+Vector3.UP*0.38, 1.0, City.GOLD)
	city.signboard(world, SPRING+Vector3(0,1.6,0.6), "SPRING", 34, City.GOLD)
	var wall := Chunky.rounded(Vector3(9.0,4.4,1.2), 0.3, Color("4d5a88"), Color("3e4a78"), Vector2.ZERO, 0.0, 0.02, 9)
	Chunky.place(world, wall, Vector3(0.6,1.1,-73.0), paint)
	for x: float in [-2.6, 3.8]:
		for y: float in [0.5, 2.1]:
			window(world, Vector3(x,y,-72.38), Vector2(1.2,1.0), true)

func build_drone():
	world.add_child(drone)
	drone.position = Vector3(0.6,4.0,DRONE_Z)
	Chunky.place(drone, Chunky.rounded(Vector3(1.2,0.6,0.9),0.26,Color("e8ecf8"),Color("8a9cc9")), Vector3.ZERO, gloss)
	orb(drone, Vector3(0,0,0.46), 0.2, HOT, 3.0)
	for s: int in [-1,1]:
		Chunky.place(drone, Chunky.rounded(Vector3(0.5,0.08,0.12),0.03,Color("3a4466"),Color("3a4466")), Vector3(s*0.75,0.25,0), paint)
		city.rim(drone, Vector3(s*1.0,0.3,0), 0.34, HOT)
	# A red searchlight cone under the drone shows where it is looking.
	var cone := CylinderMesh.new()
	cone.top_radius = 0.1
	cone.bottom_radius = 0.9
	cone.height = 1.0
	cone.radial_segments = 12
	cone.rings = 1
	var beam := MeshInstance3D.new()
	beam.mesh = cone
	var bm := soft(HOT, 1.5)
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.albedo_color = Color(HOT.r, HOT.g, HOT.b, 0.22)
	bm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	beam.material_override = bm
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	drone.add_child(beam)
	beam.position = Vector3(0,-0.55,0)
	city.rim(world, Vector3(0.6,3.45,DRONE_Z), 0.7, City.RED)

func drone_x() -> float:
	return 0.6 + sin(clock*1.6)*1.9

# ---------------------------------------------------------------- bonus + yard

func build_bonus():
	seg(-76.6, -83.0, 6.8, 6.8, 3.6, -3.6, 0.9, Color("b8c8f0"))
	segs.pop_back()
	Chunky.place(world, Chunky.rounded(Vector3(0.6,6.8,0.6),0.16,Color("2d3350"),Color("2d3350")), Vector3(-3.9,3.2,-79.8), paint)
	billboard(Vector3(-3.6,9.4,-83.4), "WHEN PIGS FLY", "(power permitting)", Color("e8f4ff"), Color("ff4d8a"), Color("48f3d2"))
	place_wings(Vector3(-1.6,0.0,-63.0))

func build_yard():
	finish_arch(GATE_AT, AMBER, Color("48f3d2"))
	# The plant's main hall behind the exit, with a glowing sign.
	var hall := Chunky.rounded(Vector3(16.0,10.0,6.0), 0.6, Color("4d5a88"), Color("3e4a78"), Vector2(0.3,0.0), 0.04, 0.03, 31)
	Chunky.place(world, hall, Vector3(0.6,5.0,-116.0), paint)
	Chunky.place(world, Chunky.rounded(Vector3(16.8,1.0,6.6),0.4,Color("ff4969"),Color("d93355")), Vector3(0.9,10.3,-116.0), paint)
	city.signboard(world, Vector3(0.6,7.6,-112.9), "OYNKOPOLIS POWER", 80, City.MINT)
	for x: float in [-4.5, 0.6, 5.7]:
		window(world, Vector3(x,3.0,-112.95), Vector2(2.2,2.6), true)

func build_plant_props():
	# Fat pipes running beside the catwalks, tesla coils and turbines.
	for side: int in [-1,1]:
		var pipe := CylinderMesh.new()
		pipe.top_radius = 0.38
		pipe.bottom_radius = 0.38
		pipe.height = 124.0
		pipe.radial_segments = 12
		pipe.rings = 1
		var p := MeshInstance3D.new()
		p.mesh = pipe
		p.material_override = soft(Color("5b6a96") if side < 0 else Color("c84b4d"))
		p.material_override.metallic = 0.5
		p.material_override.roughness = 0.4
		world.add_child(p)
		p.rotation.x = PI/2
		p.position = Vector3(side*5.4+0.6,-1.2,-52.0)
		for z in range(14, -112, -8):
			Chunky.place(world, Chunky.rounded(Vector3(0.9,0.26,0.36),0.08,AMBER,AMBER.darkened(0.2)), Vector3(side*5.4+0.6,-1.2,z), paint)
	for at: Vector3 in [Vector3(-6.2,2.0,-16.0), Vector3(7.0,1.5,-46.0), Vector3(-6.8,3.4,-92.0)]:
		var coil := Node3D.new()
		world.add_child(coil)
		coil.position = at
		Chunky.place(coil, Chunky.barrel(0.3,2.6,Color("3a4466"),Color("2d3350"),12), Vector3(0,1.3,0), paint)
		for k in range(5):
			Chunky.place(coil, Chunky.barrel(0.42-k*0.03,0.12,AMBER,AMBER,14), Vector3(0,0.5+k*0.42,0), paint)
		coils.append(orb(coil, Vector3(0,2.9,0), 0.42, CYAN, 2.2).material_override)
	for at: Vector3 in [Vector3(8.5,-0.5,-10.0), Vector3(-8.6,0.8,-58.0), Vector3(8.4,2.0,-96.0)]:
		var t := Node3D.new()
		world.add_child(t)
		t.position = at
		var body := Chunky.place(t, Chunky.barrel(1.6,1.2,Color("56668f"),Color("3a4466"),20), Vector3.ZERO, paint)
		body.rotation.z = PI/2
		var fan := Node3D.new()
		t.add_child(fan)
		fan.position = Vector3(0,0,0)
		for k in range(4):
			var blade := Chunky.place(fan, Chunky.rounded(Vector3(0.12,2.6,0.5),0.05,AMBER,AMBER.darkened(0.2)), Vector3.ZERO, paint)
			blade.rotation.x = k*PI/4
		fan.position.x = 0.7*signf(-at.x)
		turbines.append(fan)
	# Smokestacks and cooling towers on the skyline, with blinking beacons.
	for at: Vector3 in [Vector3(-22,0,-40), Vector3(24,0,-66), Vector3(-26,0,-98), Vector3(20,0,-122)]:
		var h := 26.0
		Chunky.place(world, Chunky.barrel(1.6,h,Color("46406e"),Color("36305a"),14), at+Vector3.UP*(h*0.5-6.0), paint_far)
		for k in range(3):
			Chunky.place(world, Chunky.barrel(1.68,1.0,HOT,HOT.darkened(0.2),14), at+Vector3.UP*(4.0+k*6.0), paint_far)
		beacons.append(orb(world, at+Vector3.UP*(h-5.6), 0.35, HOT, 3.0).material_override)
	for at: Vector3 in [Vector3(-38,0,-70), Vector3(36,0,-30)]:
		var tower := Chunky.rounded(Vector3(14,22,14), 5.0, Color("3a3560"), Color("2b2a4d"), Vector2.ZERO, 0.3, 0.0, 5, 0, [Vector3.DOWN])
		Chunky.place(world, tower, at+Vector3.UP*5.0, paint_far)
	steam([Vector3(-38,16.5,-70), Vector3(36,16.5,-30)], Color(0.8,0.8,1.0,0.25))

# ---------------------------------------------------------------- play

func after_action():
	super.after_action()
	if step == 0 and selected == 2 and hero.position.distance_to(TERMINAL+Vector3(0,0,1.2)) < 1.3:
		powered = true
		step = 1
		bridge_body.collision_layer = 1
		screen.text = "ONLINE"
		screen.modulate = City.MINT
		cues.cue("power")
		fx.fire(TERMINAL+Vector3.UP*1.4,20,2.2,true)
		save_at(Vector3(0.6,1.5,-22.6))
	elif step == 1 and selected == 0 and kicked == 0.0 and hero.position.distance_to(MARK) < 0.8 and practice_ball.position.distance_to(home) < 0.4:
		kicked = 0.001
		practice_ball.freeze = true

func reset_mechanism():
	kicked = 0.0

func recover_course():
	super.recover_course()
	if step == 1 and kicked == 0.0 and practice_ball.position.distance_to(home) > 0.3:
		reset_ball()

func tick_course(dt: float):
	super.tick_course(dt)
	spark_clock += dt
	hot = spark_state() == 2
	if kicked > 0.0 and step == 1:
		# The kicked core arcs forward into its socket.
		kicked = minf(1.0, kicked + dt/0.55)
		var p := BALL_HOME.lerp(SOCKET, kicked)
		p.y += sin(PI*kicked)*1.1
		practice_ball.position = p
		if kicked >= 1.0:
			lock_ball(SOCKET)
			step = 2
			door_body.collision_layer = 0
			cues.cue("plate")
			save_at(Vector3(0.6,1.5,-43.2))
	drone.position.x = drone_x()

func after_move():
	super.after_move()
	var pos := hero.position
	if hot and absf(pos.z-SPARK.z) < 2.1 and pos.y < 1.85 and absf(pos.x-0.6) < 2.0:
		die("Zapped by the live floor")
		return
	if bounce_on(SPRING, Vector2(1.5,1.2), 11.6):
		spring_squash = 1.0
	if step == 2 and on_ground and pos.y > 3.1 and pos.z < -72.6 and pos.z > -86.0 and absf(pos.x-0.6) < 3.0:
		step = 3
		save_at(Vector3(0.6,3.4,-74.6))
		cues.cue("relay")
	if absf(pos.z-DRONE_Z) < 0.75 and absf(pos.x-drone_x()) < 0.95 and pos.y > 3.0 and pos.y < 4.8:
		die("Caught by the security drone")

func target() -> Vector3:
	if step == 0: return TERMINAL+Vector3(0,0,1.2) if hero.position.z < -11.0 else Vector3(0.6,0.0,-9.0)
	if step == 1: return MARK
	if step == 2: return SPRING if hero.position.z < -56.0 else SPARK
	return city.exit_point

func hint() -> String:
	var flying := super.hint()
	if flying != "": return flying
	if step == 0:
		if hero.position.z > -11.0: return "Run the catwalk. Jump (J) the gap. Space breaks crates."
		if selected != 2: return "Switch to Glitch (3) to restart the generator."
		return "Stand on the cyan pad by the terminal and press Space."
	if step == 1:
		if hero.position.z > -28.0: return "The bridge is out. Cross it to the core."
		if selected != 0: return "Switch to Oynk (1) to kick the core."
		return "Stand on the mint ring behind the core and press Space."
	if step == 2:
		if hero.position.z > -53.0: return "Red plates are live! Cross on mint. Gold means hurry." if hot else "Cross the plates while they're mint."
		return "Jump onto the spring pad to reach the high catwalk."
	return "Dodge the drone and run down to the exit yard."

func _process(delta):
	super._process(delta)
	if not is_inside_tree(): return
	var t := smooth_clock()
	bridge.position.z = lerpf(bridge.position.z, -24.0 if powered else -18.6, 1.0-exp(-3.0*delta))
	bridge.position.y = lerpf(bridge.position.y, 1.5 if powered else 1.2, 1.0-exp(-6.0*delta))
	door.position.y = lerpf(door.position.y, 4.4 if step >= 2 else 1.5, 1.0-exp(-3.0*delta))
	var state := spark_state()
	for i in range(plates.size()):
		var c: Color = City.RED if state == 2 else (City.GOLD if state == 1 else City.MINT)
		plates[i].albedo_color = c
		plates[i].emission = c
		plates[i].emission_energy_multiplier = 1.8 + (1.2*sin(t*30.0+i) if state == 2 else 0.0)
	for a in arcs:
		a.visible = state == 2
		a.rotation.y = sin(t*40.0)*0.08
		a.position.y = 3.3 + 0.2*sin(t*23.0)
	for m in coils:
		m.emission_energy_multiplier = 1.6 + 1.4*absf(sin(t*7.0 + m.get_instance_id()%7))
	for i in range(turbines.size()):
		turbines[i].rotation.x = t*(2.0 if powered else 0.4) + i
	for m in beacons:
		m.emission_energy_multiplier = 4.0 if fmod(t, 1.6) < 0.25 else 0.3
	spring_squash = maxf(0.0, spring_squash-delta*3.0)
	spring_pad.scale = Vector3(1.0+0.15*spring_squash, 1.0-0.45*spring_squash, 1.0+0.15*spring_squash)
	drone.position.x = 0.6 + sin(t*1.6)*1.9
	drone.position.y = 4.0 + 0.12*sin(t*5.0)

func sound_patrols() -> Array:
	return [[drone, "loop_drone", "bot_beep"]]

func shot_spots() -> Array:
	return [
		["start", Vector3(0,0,13.0), 0.0, false],
		["generator", Vector3(-0.6,1.5,-12.8), 0.0, false],
		["core", Vector3(0.6,1.5,-28.6), 0.0, false],
		["sparks", Vector3(0.6,1.5,-44.4), 2.6, false, 2],
		["spring", Vector3(0.2,0,-62.6), 0.0, false, 2],
		["flight", Vector3(-3.2,5.6,-70.0), 0.0, true, 2],
		["billboard", Vector3(-3.6,6.8,-77.2), 0.0, true, 2],
		["drone", Vector3(0.6,3.4,-75.6), 0.3, false, 3],
		["finish", Vector3(0.6,0,-103.5), 0.0, false, 3],
	]

func shot_state(n: int):
	step = n
	powered = n >= 1
	bridge.position = Vector3(0.6,1.5,-24.0) if powered else Vector3(0.6,1.2,-18.6)
	door.position.y = 4.4 if n >= 2 else 1.5
	door_body.collision_layer = 0 if n >= 2 else 1
	bridge_body.collision_layer = 1 if powered else 0


