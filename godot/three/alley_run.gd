extends "res://three/run_base.gd"
# Service Alley, rebuilt as a dusk run through the back streets. Porkchop
# smashes the delivery shutters, a grate bridge of steam vents blasts on a
# beat, a courier bot zips across the lane, an awning bounces you up to the
# rooftops, and the exit gate waits past the water tanks. The tiny wings
# reach a neon billboard above the street.

const SHUTTER_Z := -12.0
const SMASH := Vector3(0.0,0.0,-10.6)
const STEAM_FROM := -31.0
const STEAM_TO := -41.0
const VENTS := [-32.6, -36.0, -39.4]
const COURIER_Z := -60.0
const AWNING := Vector3(0.6,0.0,-70.2)
const GATE_AT := Vector3(0.6,0.0,-106.5)
const BRICK := Color("b85a4a")
const NEON_PINK := Color("ff4fa3")
const NEON_TEAL := Color("3ff0d0")
const NEON_GOLD := Color("ffc44a")

var shutters := Node3D.new()
var shutter_body := StaticBody3D.new()
var shutter_bits: Array[Node3D] = []
var smashed := 0.0
var hot := false
var steam_clock := 0.0
var hazard_at := Vector3(0.6,1.4,-36.0)
var vent_puffs: Array[CPUParticles3D] = []
var vent_lights: Array[StandardMaterial3D] = []
var courier := Node3D.new()
var courier_wheels: Array[Node3D] = []
var awning := Node3D.new()
var awning_squash := 0.0
var neon: Array[StandardMaterial3D] = []
var fans: Array[Node3D] = []

func build_course():
	number = 2
	title = "Service Alley"
	theme_color = Color("ff4fa3")
	tagline = "Cut through the back streets before the noodle bars open."
	instructions = "01    Porkchop (2) smashes the delivery shutters.\n02    Cross the grate bridge between steam blasts.\n03    Dodge the courier, then bounce off the awning.\n04    Run the rooftops to the exit gate.\nBonus    Tiny wings. Pigs can fly, parking permitting."
	labels = ["SHUTTERS","STEAM BRIDGE","ROOFTOPS","EXIT GATE"]
	has_ball = false
	surface_kind = "deck"
	power_sound = "shutters"
	path_top = Color("b9a8c4")
	path_board = Color("8d7a9c")
	path_side = Color("5d4a6e")
	path_trim = NEON_GOLD
	leg_color = Color("3a2d4a")
	walls = [BRICK, Color("8a4a5a"), Color("c07a52"), Color("5a5a7a"), Color("6a4a6e"), Color("4a6a7a"), Color("a0584e")]
	roofs = [Color("2b2440"), NEON_PINK, NEON_TEAL, NEON_GOLD, Color("3a3050")]
	lit_windows = 0.6
	lamp_color = Color("ffb07a")
	street_color = Color("2a2036")
	gate = GATE_AT
	keep_clear = [SHUTTER_Z, -24.0, STEAM_FROM, STEAM_TO, COURIER_Z, AWNING.z, -87.3]
	begin_world("run_alley", false)
	seg(15.0, 4.0, 0.0, 0.0, 5.6)
	seg(1.8, -20.0, 0.0, 0.0, 4.0)
	seg(-19.8, -24.2, 0.0, 1.4, 4.0, 0.6)
	seg(-24.0, -31.0, 1.4, 1.4, 4.6, 0.6)
	seg(-31.0, -41.0, 1.4, 1.4, 3.4, 0.6, 0.4, Color("9aa6c4"))
	seg(-41.0, -51.0, 1.4, 1.4, 4.6, 0.6)
	seg(-51.0, -55.2, 1.4, 0.0, 4.6, 0.6)
	seg(-55.0, -72.6, 0.0, 0.0, 5.4, 0.6)
	seg(-72.6, -86.4, 3.4, 3.4, 4.6, 0.6, 4.2)
	seg(-88.2, -94.0, 3.4, 3.4, 4.2, 0.6, 4.2)
	seg(-94.0, -100.4, 3.4, 0.0, 4.2, 0.6)
	seg(-100.2, -112.0, 0.0, 0.0, 8.0, 0.6, 0.7, Color("d8c8e0"))
	for at: Vector3 in [Vector3(1.8,0,10.0), Vector3(-1.8,0,6.6), Vector3(-1.2,0,-4.0), Vector3(2.0,1.4,-46.0), Vector3(-1.4,0,-57.6)]:
		crate(at, NEON_PINK)
	build_shutters()
	build_steam_bridge()
	build_courier()
	build_awning()
	build_bonus()
	build_exit()
	build_city(1917, 18.0, -118.0, func(z, side): return side < 0 and z < -64.0 and z > -86.0)
	build_alley_props()
	lamp_posts(12.0, -108.0)
	bunting([-5.0, -22.0, -46.0, -62.0, -92.0, -103.0], [NEON_PINK, NEON_TEAL, NEON_GOLD, Color("c48cff")], 4.6)
	pots([Vector3(-2.4,0,12.5),Vector3(2.2,0,-17.0),Vector3(-1.8,1.4,-27.0),Vector3(2.6,0,-66.0),Vector3(2.4,3.4,-83.0),Vector3(-3.0,0,-104.0)],
		[NEON_PINK, NEON_GOLD, Color("ffffff"), NEON_TEAL])
	birds([Vector3(1.9,0.25,-2.0), Vector3(-1.2,1.65,-48.0), Vector3(2.4,3.65,-91.0)])
	cheer(Vector3(-4.2,0.0,-109.0), ["Glitch","Snort","Grumble"])
	steam([Vector3(-6.5,2.0,-8.0), Vector3(6.8,3.0,-27.0), Vector3(-7.0,4.5,-64.0), Vector3(7.2,6.0,-96.0)], Color(1.0,0.85,0.95,0.3))
	for at in [Vector3(0,0,8.0),Vector3(1.2,0,-2.0),Vector3(0.6,1.4,-27.5),Vector3(0.6,1.4,-45.0),
			Vector3(0.6,3.4,-80.0),Vector3(-1.5,0,-104.0)]:
		city.pickup(at)
	for at: Vector3 in [Vector3(-1.4,3.0,-66.2), Vector3(-2.6,5.0,-70.0), Vector3(-3.6,6.8,-73.6)]:
		city.pickup(at - Vector3.UP*0.76)
	city.hide_fuse(Vector3(-4.0,6.8,-80.0))
	for part in [shutters, courier, awning] + shutter_bits + fans:
		live(part)
	finish_world()

func _ready():
	super._ready()
	select_hero(1)
	hud.update_display()

# ---------------------------------------------------------------- shutters

func build_shutters():
	world.add_child(shutters)
	shutters.position = Vector3(0.0,0.0,SHUTTER_Z)
	# A corrugated roller shutter in a brick arch, bolted shut.
	for i in range(8):
		var bit := Node3D.new()
		shutters.add_child(bit)
		bit.position = Vector3(0, 0.22+i*0.42, 0)
		var c := Color("d8564e") if i%2 else Color("ef7a56")
		Chunky.place(bit, Chunky.rounded(Vector3(4.2,0.4,0.24),0.1,c,c.darkened(0.2)), Vector3.ZERO, paint)
		shutter_bits.append(bit)
	city.signboard(shutters, Vector3(0,2.2,0.2), "DELIVERIES", 40, City.MILK)
	city.signboard(shutters, Vector3(0,1.5,0.2), "NO PIGS", 28, City.MILK)
	for s: int in [-1,1]:
		Chunky.place(world, Chunky.rounded(Vector3(0.8,4.6,0.9),0.18,BRICK,BRICK.darkened(0.2)), Vector3(s*2.5,2.3,SHUTTER_Z), paint)
	Chunky.place(world, Chunky.rounded(Vector3(5.8,0.9,1.0),0.2,BRICK.lightened(0.1),BRICK), Vector3(0,4.9,SHUTTER_Z), paint)
	city.signboard(world, Vector3(0,5.0,SHUTTER_Z+0.55), "LOADING  BAY  2", 34, NEON_GOLD)
	city.rim(world, SMASH+Vector3.UP*0.05, 0.6, City.MINT)
	city.signboard(world, SMASH+Vector3(1.7,0.5,0.4), "02   PORKCHOP", 28, City.MINT)
	world.add_child(shutter_body)
	shutter_body.position = Vector3(0.0,1.7,SHUTTER_Z)
	var hit := CollisionShape3D.new()
	hit.shape = BoxShape3D.new()
	hit.shape.size = Vector3(4.4,3.4,0.5)
	shutter_body.add_child(hit)

# ---------------------------------------------------------------- steam

func build_steam_bridge():
	# A grate bridge over the service yard with three vents that blast on a beat.
	for z: float in VENTS:
		var vent := Node3D.new()
		world.add_child(vent)
		vent.position = Vector3(0.6,1.41,z)
		var light := soft(City.MINT, 1.8)
		vent_lights.append(light)
		var ring := MeshInstance3D.new()
		ring.mesh = Chunky.rounded(Vector3(2.6,0.05,1.0),0.02,Color.WHITE,Color.WHITE)
		ring.material_override = light
		vent.add_child(ring)
		for k in range(5):
			Chunky.place(vent, Chunky.rounded(Vector3(0.1,0.06,0.9),0.02,Color("3a3050"),Color("3a3050")), Vector3(-1.0+k*0.5,0.03,0), paint)
		var puff := CPUParticles3D.new()
		vent.add_child(puff)
		puff.emitting = false
		puff.amount = 26
		puff.lifetime = 0.9
		puff.explosiveness = 0.2
		puff.direction = Vector3.UP
		puff.spread = 12.0
		puff.initial_velocity_min = 5.0
		puff.initial_velocity_max = 7.0
		puff.gravity = Vector3(0,-1.5,0)
		puff.scale_amount_min = 0.7
		puff.scale_amount_max = 1.5
		puff.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		puff.emission_box_extents = Vector3(1.1,0.05,0.35)
		var q := QuadMesh.new()
		q.size = Vector2.ONE*0.9
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.albedo_texture = look.puff_texture()
		m.albedo_color = Color(1.0,0.95,1.0,0.7)
		q.material = m
		puff.mesh = q
		vent_puffs.append(puff)
	# Pipes that feed the vents, and a warning sign.
	for s: int in [-1,1]:
		var pipe := CylinderMesh.new()
		pipe.top_radius = 0.22
		pipe.bottom_radius = 0.22
		pipe.height = 11.0
		pipe.radial_segments = 10
		pipe.rings = 1
		var p := MeshInstance3D.new()
		p.mesh = pipe
		p.material_override = soft(Color("c8b06a") if s < 0 else Color("8a9cc9"))
		p.material_override.metallic = 0.5
		p.material_override.roughness = 0.35
		world.add_child(p)
		p.rotation.x = PI/2
		p.position = Vector3(0.6+s*1.95,1.2,(STEAM_FROM+STEAM_TO)*0.5)
	city.signboard(world, Vector3(-1.6,3.2,STEAM_FROM+0.8), "HOT  STEAM", 32, City.RED)
	for z: float in [STEAM_FROM, STEAM_TO]:
		for s: int in [-1,1]:
			Chunky.place(world, Chunky.rounded(Vector3(0.24,5.0,0.24),0.08,Color("3a3050"),Color("3a3050")), Vector3(0.6+s*1.8,-1.1,z), paint)

func steam_state() -> int:
	# 4.2 s beat: 0 safe, 1 warning, 2 blasting.
	var t := fmod(steam_clock, 4.2)
	if t >= 2.8: return 2
	if t > 2.1: return 1
	return 0

# ---------------------------------------------------------------- courier

func build_courier():
	world.add_child(courier)
	courier.position = Vector3(0.6,0.0,COURIER_Z)
	# A boxy delivery bot on a scooter base with a little flag.
	Chunky.place(courier, Chunky.rounded(Vector3(1.3,0.32,0.9),0.14,Color("3a3050"),Color("2b2440")), Vector3(0,0.36,0), paint)
	Chunky.place(courier, Chunky.rounded(Vector3(1.0,0.9,0.8),0.22,NEON_GOLD,NEON_GOLD.darkened(0.2)), Vector3(0,1.0,0), paint)
	Chunky.place(courier, Chunky.rounded(Vector3(0.7,0.26,0.06),0.08,Color("101828"),Color("101828")), Vector3(0,1.15,0.42), gloss)
	for s: int in [-1,1]:
		orb(courier, Vector3(s*0.18,1.15,0.46), 0.07, NEON_TEAL, 3.0)
		var w := Node3D.new()
		courier.add_child(w)
		w.position = Vector3(s*0.5,0.2,0)
		var wheel := Chunky.place(w, Chunky.barrel(0.2,0.16,Color("222233"),Color("222233"),12), Vector3.ZERO, paint)
		wheel.rotation.z = PI/2
		courier_wheels.append(w)
	Chunky.place(courier, Chunky.barrel(0.03,1.2,Color("e8ecf8"),Color("e8ecf8"),6), Vector3(-0.4,1.9,-0.2), paint)
	Chunky.place(courier, Chunky.rounded(Vector3(0.46,0.3,0.04),0.02,NEON_PINK,NEON_PINK), Vector3(-0.18,2.35,-0.2), paint)
	city.signboard(courier, Vector3(0,1.62,0.44), "RUSH", 22, City.INK)
	city.rim(world, Vector3(0.6,0.03,COURIER_Z), 1.0, City.RED)

func courier_x() -> float:
	return 0.6 + sin(clock*1.35)*2.2

# ---------------------------------------------------------------- awning + bonus

func build_awning():
	world.add_child(awning)
	awning.position = AWNING
	# A striped shop awning, low enough to bounce on.
	var pad := StaticBody3D.new()
	world.add_child(pad)
	pad.position = AWNING+Vector3.UP*0.2
	var hit := CollisionShape3D.new()
	hit.shape = BoxShape3D.new()
	hit.shape.size = Vector3(3.0,0.4,2.2)
	pad.add_child(hit)
	for i in range(5):
		var c := NEON_PINK if i%2 else Color("fff2f6")
		Chunky.place(awning, Chunky.rounded(Vector3(0.62,0.3,2.2),0.12,c,c.darkened(0.15)), Vector3(-1.24+i*0.62,0.22,0), paint)
	for s: int in [-1,1]:
		Chunky.place(awning, Chunky.barrel(0.08,0.4,Color("e8ecf8"),Color("b8bfd2"),8), Vector3(s*1.3,0.0,0.9), paint)
	city.rim(world, AWNING+Vector3.UP*0.42, 1.0, City.GOLD)
	city.signboard(world, AWNING+Vector3(0,1.6,0.8), "BOUNCE", 34, City.GOLD)
	# The shop behind it, with its sign, windows and a second storey.
	var shop := Chunky.rounded(Vector3(9.0,4.4,1.2), 0.3, Color("8a4a5a"), Color("6e3a4a"), Vector2.ZERO, 0.0, 0.02, 11)
	Chunky.place(world, shop, Vector3(0.6,1.1,-73.0), paint)
	city.signboard(world, Vector3(0.6,2.7,-72.35), "NOODLE  HOUSE", 40, NEON_TEAL)
	for x: float in [-2.6, 3.8]:
		window(world, Vector3(x,1.1,-72.38), Vector2(1.4,1.2), true)

func build_bonus():
	seg(-76.6, -83.0, 6.8, 6.8, 3.6, -3.6, 0.9, Color("e0c8e8"))
	segs.pop_back()
	Chunky.place(world, Chunky.rounded(Vector3(0.6,6.8,0.6),0.16,Color("3a3050"),Color("3a3050")), Vector3(-3.9,3.2,-79.8), paint)
	billboard(Vector3(-3.6,9.4,-83.4), "WHEN PIGS FLY", "(parking permitting)", Color("fff2f6"), Color("7a3aff"), NEON_PINK)
	place_wings(Vector3(-1.6,0.0,-64.6))

func build_exit():
	finish_arch(GATE_AT, NEON_PINK, NEON_TEAL)
	var depot := Chunky.rounded(Vector3(16.0,9.0,6.0), 0.6, Color("6a4a6e"), Color("5a3a5e"), Vector2(0.3,0.0), 0.04, 0.03, 41)
	Chunky.place(world, depot, Vector3(0.6,4.5,-116.0), paint)
	Chunky.place(world, Chunky.rounded(Vector3(16.8,1.0,6.6),0.4,NEON_TEAL,NEON_TEAL.darkened(0.3)), Vector3(0.9,9.3,-116.0), paint)
	city.signboard(world, Vector3(0.6,6.8,-112.9), "OYNKOPOLIS  DEPOT", 80, NEON_PINK)
	for x: float in [-4.5, 0.6, 5.7]:
		window(world, Vector3(x,2.8,-112.95), Vector2(2.2,2.6), true)

func build_alley_props():
	# Neon shop signs on the alley walls, glowing in the dusk.
	var words := ["RAMEN", "OPEN", "ARCADE", "24H", "LAUNDRY", "DUMPLINGS", "KARAOKE", "TEA"]
	var colors := [NEON_PINK, NEON_TEAL, NEON_GOLD, Color("c48cff")]
	var i := 0
	for z in range(10, -104, -9):
		var side := -1 if i%2 == 0 else 1
		var x := path_x(z) + side*(path_half(z)+1.15)
		var y := path_height(z) + 2.6 + (i%3)*0.5
		var c: Color = colors[i%colors.size()]
		var board := Chunky.rounded(Vector3(0.18,0.8,2.2),0.06,Color("2b2440"),Color("2b2440"))
		Chunky.place(world, board, Vector3(x,y,z), paint)
		var label := city.signboard(world, Vector3(x-side*0.12,y,z), words[i%words.size()], 30, c)
		label.rotation.y = -side*PI/2
		var tube := Chunky.rounded(Vector3(0.06,0.06,2.3),0.02,Color.WHITE,Color.WHITE)
		var t := Chunky.place(world, tube, Vector3(x-side*0.12,y-0.46,z), glow(c, 2.6))
		i += 1
	# Dumpsters, crates of cabbages and fire escapes down the walls.
	for at: Vector3 in [Vector3(-3.2,0,9.0), Vector3(2.6,0,-6.0), Vector3(3.2,0,-58.0), Vector3(-3.6,0,-101.0)]:
		var d := Node3D.new()
		world.add_child(d)
		d.position = at
		Chunky.place(d, Chunky.rounded(Vector3(1.8,1.0,1.0),0.12,Color("3f7a5a"),Color("2f5a44")), Vector3(0,0.5,0), paint)
		Chunky.place(d, Chunky.rounded(Vector3(1.9,0.14,1.1),0.05,Color("2f5a44"),Color("2f5a44"), Vector2.ZERO, 0.0, 0.0, 1), Vector3(0,1.06,-0.1), paint)
	for at: Vector3 in [Vector3(-3.4,2.0,-3.0), Vector3(3.4,3.0,-36.0), Vector3(-3.6,2.5,-58.0)]:
		for k in range(3):
			Chunky.place(world, Chunky.rounded(Vector3(0.9,0.08,2.4),0.03,Color("3a3050"),Color("3a3050"), Vector2.ZERO, 0.0, 0.0, 1), at+Vector3(0,k*1.6,0), paint)
			for s: int in [-1,1]:
				Chunky.place(world, Chunky.rounded(Vector3(0.05,0.6,0.05),0.02,Color("3a3050"),Color("3a3050"), Vector2.ZERO, 0.0, 0.0, 1), at+Vector3(0,k*1.6+0.3,s*1.15), paint)
	# Rooftop fans and water tanks, then the city's big signs far off.
	for at: Vector3 in [Vector3(3.4,3.4,-78.0), Vector3(-2.4,3.4,-91.0)]:
		var f := Node3D.new()
		world.add_child(f)
		f.position = at
		Chunky.place(world, Chunky.rounded(Vector3(1.2,0.8,1.2),0.16,Color("8a9cc9"),Color("5a6a96")), at+Vector3.UP*0.4, paint)
		f.position = at+Vector3.UP*0.84
		for k in range(3):
			var blade := Chunky.place(f, Chunky.rounded(Vector3(0.9,0.04,0.2),0.02,Color("e8ecf8"),Color("b8bfd2")), Vector3.ZERO, paint)
			blade.rotation.y = k*PI/3
		fans.append(f)
	for at: Vector3 in [Vector3(-7.0,8.0,-84.0), Vector3(7.4,7.0,-98.0)]:
		Chunky.place(world, Chunky.barrel(1.1,2.2,Color("a0584e"),Color("7a4038"),14), at, paint)
		Chunky.place(world, Chunky.rounded(Vector3(2.4,0.5,2.4),0.5,Color("5a3a3a"),Color("4a2a2a")), at+Vector3.UP*1.3, paint)
	for at: Vector3 in [Vector3(-26,14,-60), Vector3(28,18,-92), Vector3(-30,20,-130)]:
		var c: Color = colors[int(absf(at.x))%colors.size()]
		Chunky.place(world, Chunky.rounded(Vector3(10,3.2,0.4),0.2,Color("1c1530"),Color("1c1530")), at, paint_far)
		var l := city.signboard(world, at+Vector3(0,0,0.3), "OYNK  OYNK" if at.x < 0 else "NOODLES", 120, c)
		neon.append(glow(c, 2.2))

# ---------------------------------------------------------------- play

func after_action():
	super.after_action()
	if step == 0 and selected == 1 and hero.position.distance_to(SMASH) < 1.6:
		step = 1
		smashed = 0.001
		shutter_body.collision_layer = 0
		cues.cue("power")
		fx.fire(hero.position+Vector3(0,1.0,-1.0),24,2.7,true)
		save_at(Vector3(0.0,0.0,-13.6))

func tick_course(dt: float):
	super.tick_course(dt)
	steam_clock += dt
	hot = steam_state() == 2
	var pos := hero.position
	surface_kind = "metal" if pos.z < -24.0 and pos.z > -51.0 and pos.y > 1.0 else ("wood" if pos.y > 3.0 else "deck")
	if step == 1 and on_ground and pos.z < -41.6 and pos.y > 1.1:
		step = 2
		save_at(Vector3(0.6,1.4,-43.0))
		cues.cue("relay")
	courier.position.x = courier_x()

func after_move():
	super.after_move()
	var pos := hero.position
	if hot and pos.y < 2.6 and pos.y > 1.0 and absf(pos.x-0.6) < 1.5:
		for z: float in VENTS:
			if absf(pos.z-z) < 0.9:
				hazard_at = Vector3(0.6,1.4,z)
				die("Scalded by the steam vent")
				return
	if bounce_on(AWNING, Vector2(1.6,1.2), 11.6):
		awning_squash = 1.0
	if step == 2 and on_ground and pos.y > 3.1 and pos.z < -72.6 and pos.z > -86.4 and absf(pos.x-0.6) < 3.0:
		step = 3
		save_at(Vector3(0.6,3.4,-74.6))
		cues.cue("relay")
	if absf(pos.z-COURIER_Z) < 0.8 and absf(pos.x-courier_x()) < 1.0 and pos.y < 1.6:
		die("Run over by the courier")

func target() -> Vector3:
	if step == 0: return SMASH
	if step == 1: return Vector3(0.6,1.4,-43.0)
	if step == 2: return AWNING
	return city.exit_point

func hint() -> String:
	var flying := super.hint()
	if flying != "": return flying
	if step == 0:
		if hero.position.z > 2.0: return "Run the alley. Jump (J) the gap. Space breaks crates."
		if selected != 1: return "Switch to Porkchop (2) to smash the shutters."
		return "Stand on the mint ring by the shutters and press Space."
	if step == 1:
		if hero.position.z > -29.0: return "Up the fire escape to the grate bridge."
		return "Steam is blasting! Wait for the vents to go mint." if hot else "Cross the vents while they're mint. Gold means hurry."
	if step == 2:
		if hero.position.z > -61.5: return "Time the courier bot, then head for the striped awning."
		return "Jump onto the awning to bounce up to the rooftops."
	return "Run the rooftops and jump the gap to the exit gate."

func _process(delta):
	super._process(delta)
	if not is_inside_tree(): return
	var t := smooth_clock()
	if smashed > 0.0:
		smashed = minf(1.0, smashed + delta*1.6)
		for i in range(shutter_bits.size()):
			var b := shutter_bits[i]
			var k := float(i)/shutter_bits.size()
			b.position = Vector3(sin(i*2.1)*smashed*2.0, 0.22+i*0.42 + smashed*(1.5-k)*1.2 - smashed*smashed*3.2, -smashed*(2.0+k*2.0))
			b.rotation = Vector3(smashed*(1.0+k)*1.4, 0.0, sin(i*1.3)*smashed)
			b.visible = smashed < 0.98
	var state := steam_state()
	for i in range(VENTS.size()):
		var c: Color = City.RED if state == 2 else (City.GOLD if state == 1 else City.MINT)
		vent_lights[i].albedo_color = c
		vent_lights[i].emission = c
		vent_puffs[i].emitting = state == 2
	awning_squash = maxf(0.0, awning_squash-delta*3.0)
	awning.scale = Vector3(1.0+0.1*awning_squash, 1.0-0.5*awning_squash, 1.0+0.1*awning_squash)
	var cx := 0.6 + sin(t*1.35)*2.2
	courier.position.x = cx
	courier.rotation.y = PI/2 * signf(cos(t*1.35))
	for w in courier_wheels:
		w.rotation.x = t*12.0
	for f in fans:
		f.rotation.y = t*5.0
	for m in neon:
		m.emission_energy_multiplier = 2.2 + 0.6*sin(t*9.0 + m.get_instance_id()%5)

func sound_patrols() -> Array:
	return [[courier, "loop_bot", "bot_beep"]]

func shot_spots() -> Array:
	return [
		["start", Vector3(0,0,13.0), 0.0, false],
		["shutters", Vector3(0.0,0,-6.4), 0.0, false],
		["fire-escape", Vector3(0.6,1.4,-26.6), 0.0, false, 1],
		["steam", Vector3(0.6,1.4,-29.4), 3.2, false, 1],
		["courier", Vector3(0.6,0,-54.0), 0.6, false, 2],
		["flight", Vector3(-2.6,5.4,-70.0), 0.0, true, 2],
		["billboard", Vector3(-3.6,6.8,-77.2), 0.0, true, 2],
		["rooftops", Vector3(0.6,3.4,-75.6), 0.0, false, 3],
		["finish", Vector3(0.6,0,-103.5), 0.0, false, 3],
	]

func shot_state(n: int):
	step = n
	steam_clock = 3.2 if n == 1 else 0.0
	shutter_body.collision_layer = 0 if n >= 1 else 1
	for b in shutter_bits: b.visible = n == 0

