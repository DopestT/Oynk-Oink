extends "res://three/run_base.gd"
# Power Plant as a runner: the pig runs by itself and the player dodges
# between three lanes, jumps and smashes. Tricks are done on the run: run
# through a crew ring to tag that pig in, then press Action in time. Glitch
# zaps the bridge out over the gap and Oynk kicks the core to lift the shutter.
# The path winds left and right, climbs to a high catwalk on a spring and
# runs down into the exit yard. The tiny wings still reach a billboard roof.
#
# Keys: Left / Right (or A / D) change lane, Up / W / J jump, Space or
# Down / S act. Touch: swipe left or right to change lane, tap or swipe up
# to jump, swipe down to act.
const RunGait = preload("res://three/run_gait.gd")
var run_gait
const RunnerGear = preload("res://three/runner_gear.gd")
# Each pig's special, done with Action anywhere on the run.
const SPECIALS := ["ROCKET KICK", "GROUND SMASH", "PIXEL BLINK", "SPRING PAD", "SOUND BLAST", "MAGNET", "PROPELLER HOP", "SLOW TIME"]
# The specials made so far. The others smash crates until theirs are in.
const BUILT := [0, 1, 2, 3, 4, 5, 6, 7]
const COOLDOWN := [1.2, 1.2, 1.2, 1.6, 1.6, 2.0, 1.4, 4.0]

const RUN_SPEED := 8.0
const LANE := 1.7
const HIGH := 3.4
# Where things are along the run (z).
const GAP_1 := [-37.0, -40.4]
const GLITCH_RING := -52.0
const ZAP_FROM := -56.0
const ZAP_TO := -70.0
const BRIDGE_GAP := [-74.0, -86.0]
const SPARK_ROWS := [-94.0, -101.0, -108.0, -115.0]
const SPARK_LIVE := [[-1,0], [0,1], [-1,1], [0,1]]
const OYNK_RING := -126.0
const CORE_Z := -142.0
const NIBBLES_RING := -164.5
const PORKCHOP_RING := -277.0
const WALL_Z := -284.0
const WALL_TOP := 3.0
const SOCKET_Z := -157.0
const SHUTTER_Z := -161.0
const DRONE_ZS := [-178.0, -190.0, -202.0]
const WINGS_Z := -206.0
const SPRING_Z := -225.0
const HIGH_FROM := -229.5
const HIGH_GAPS := [[-252.0, -255.2], [-270.0, -273.4]]
const HIGH_TO := -292.0
const RAMP_TO := -300.0
const GATE_Z := -320.0
const END_Z := -334.0
const ROOF := [-236.0, -258.0]
const ROOF_Y := 8.2
const STEEL := Color("8a9cc9")
const AMBER := Color("ffb43c")
const HOT := Color("ff4969")
const CYAN := Color("48f3d2")

var lane := 0
var pace := 0.0
var slow_left := 0.0
var hold_left := 0.0
var spin_left := 0.0
var touches := {}
var zapped := false
var bridge := Node3D.new()
var bridge_body := StaticBody3D.new()
var kicked := 0.0
var core := Node3D.new()
var socket_light: StandardMaterial3D
var shutter := Node3D.new()
var shutter_open := 0.0
var drones: Array[Node3D] = []
var beams: Array[MeshInstance3D] = []
var barrels: Array = []   # [node, lane, start z, released at]
var pipes: Array = []     # [z, y]
var rings: Array = []     # [node, z, pig]
var spark_mats: Array[StandardMaterial3D] = []
var arcs: Array[Node3D] = []
var coils: Array[StandardMaterial3D] = []
var turbines: Array[Node3D] = []
var beacons: Array[StandardMaterial3D] = []
var spring_pad := Node3D.new()
var spring_squash := 0.0
var prompt: Label3D
var screen: Label3D
var roof_body: StaticBody3D
var special_cool := 0.0
var hover_left := 0.0
var pulled: Array = []       # [pickup, from, time]
var effects: Array = []      # [node, age, life, kind]
var debris: Array = []       # [node, velocity, spin, life]
var wall := Node3D.new()
var bricks: Array[Node3D] = []
var wall_hits := 0
var wall_ready := 0.0
var slow_time := 0.0
var tint := ColorRect.new()
var special_label := Label.new()

# ---------------------------------------------------------------- the path

# The path winds gently left and right as it runs into the screen.
func center_x(z: float) -> float:
	var t := clampf((12.0 - z)/30.0, 0.0, 1.0)
	var end := clampf((z - GATE_Z)/22.0, 0.0, 1.0)
	return 3.4*sin(-z*TAU/118.0)*t*end

func ground(z: float) -> float:
	if z <= HIGH_FROM and z > HIGH_TO: return HIGH
	if z <= HIGH_TO and z > RAMP_TO: return lerpf(HIGH, 0.0, (HIGH_TO - z)/(HIGH_TO - RAMP_TO))
	return 0.0

func in_gap(z: float) -> bool:
	if z <= GAP_1[0] and z >= GAP_1[1]: return true
	if z <= BRIDGE_GAP[0] and z >= BRIDGE_GAP[1]: return not zapped
	for g in HIGH_GAPS:
		if z <= g[0] and z >= g[1]: return true
	return false

func lane_width(z: float) -> float:
	# The lanes close up into the middle for the gate.
	return LANE*clampf((z - (GATE_Z+2.0))/12.0, 0.0, 1.0)

func lane_x(z: float, l: int) -> float:
	return center_x(z) + l*lane_width(z)

# The base's path questions, answered from the winding path.
func path_height(z: float) -> float: return ground(z)
func path_half(z: float) -> float: return 3.0 if z > GATE_Z+4.0 else 4.0
func path_x(z: float) -> float: return center_x(z)
func on_path(z: float) -> bool: return z < 18.0 and z > END_Z and not in_gap(z)

func build_track():
	# Pieces every 3 m, split exactly where the deck steps up, slopes or stops,
	# so no piece bridges a step or leaves a lip to catch on.
	var cuts: Array[float] = []
	var z := 18.0
	while z > END_Z:
		cuts.append(z)
		z -= 3.0
	for k: float in [HIGH_FROM, HIGH_TO, RAMP_TO, GAP_1[0], GAP_1[1], BRIDGE_GAP[0], BRIDGE_GAP[1]]:
		cuts.append(k)
	for g in HIGH_GAPS:
		cuts.append(g[0])
		cuts.append(g[1])
	cuts.append(END_Z)
	cuts.sort()
	cuts.reverse()
	for i in range(cuts.size()-1):
		var z0 := cuts[i]
		var z1 := cuts[i+1]
		if z0 - z1 < 0.05: continue
		var mid := (z0 + z1)*0.5
		if not in_gap(mid) and not (mid <= BRIDGE_GAP[0] and mid >= BRIDGE_GAP[1]):
			piece(z0, z1)

func piece(z0: float, z1: float):
	# One short deck piece between two points on the path, turned to follow it.
	# Heights come from just inside the piece, so a piece that starts at a step takes the new height.
	var a := Vector3(center_x(z0), ground(z0 - 0.01), z0)
	var b := Vector3(center_x(z1), ground(z1 + 0.01), z1)
	var dir := (b - a)
	var sloped := absf(a.y - b.y) > 0.01
	var length := dir.length() + (0.05 if sloped else 0.35)
	var forward := dir.normalized()
	var basis := Basis.looking_at(forward, Vector3.UP)
	var high := ground((z0+z1)*0.5) > HIGH - 0.01 and absf(ground(z0) - ground(z1)) < 0.01
	var thick := 4.2 if high else 0.7
	var body := StaticBody3D.new()
	world.add_child(body)
	body.transform = Transform3D(basis, (a+b)*0.5 - basis.y*thick*0.5)
	var hit := CollisionShape3D.new()
	hit.shape = BoxShape3D.new()
	hit.shape.size = Vector3(6.0, thick, length)
	body.add_child(hit)
	var tint := STEEL if int(-z0/3.0)%2 == 0 else STEEL.lightened(0.08)
	Chunky.place(body, Chunky.rounded(Vector3(6.0, thick, length), 0.16, tint, Color("3a4466"), Vector2.ZERO, 0.0, 0.0, 1, 0, [Vector3.DOWN]), Vector3.ZERO, paint)
	# Lane lines and amber edges.
	for l: int in [-1, 1]:
		Chunky.place(body, Chunky.rounded(Vector3(0.06, 0.04, length-0.5), 0.02, Color("c8d4f0"), Color("c8d4f0"), Vector2.ZERO, 0.0, 0.0, 1), Vector3(l*LANE*0.5, thick*0.5+0.02, 0), paint)
		Chunky.place(body, Chunky.rounded(Vector3(0.24, 0.2, length), 0.07, AMBER, AMBER.darkened(0.15), Vector2.ZERO, 0.0, 0.0, 1), Vector3(l*2.88, thick*0.5+0.08, 0), paint)
	if not high and int(-z0/3.0)%3 == 0:
		for s: int in [-1, 1]:
			Chunky.place(body, Chunky.rounded(Vector3(0.5, 8.0, 0.5), 0.12, leg_color, leg_color, Vector2.ZERO, 0.0, 0.0, 1, 0, [Vector3.DOWN]), Vector3(s*2.4, -4.3, 0), paint)

# ---------------------------------------------------------------- building

func build_course():
	number = 1
	title = "Power Plant"
	theme_color = CYAN
	tagline = "The night shift is running late. So are you. Don't stop."
	instructions = "The pig runs by itself.\nLeft / Right (or swipe)    change lane\nJ or Up (or tap)    jump\nSpace or Down (or swipe down)    act and smash\nRun through a crew ring to tag that pig in, then act in time."
	labels = ["GLITCH ZAP", "OYNK KICK", "HIGH CATWALK", "EXIT YARD"]
	has_ball = false
	surface_kind = "metal"
	power_sound = "generator"
	path_top = STEEL
	path_side = Color("3a4466")
	path_trim = AMBER
	leg_color = Color("2d3350")
	walls = [Color("8a5a52"),Color("5f6a80"),Color("9a6a48"),Color("4f7478"),Color("6e5a86"),Color("7c7268"),Color("a05a4a")]
	roofs = [Color("ff4969"),Color("ffb43c"),Color("3a3f52"),Color("5a4038"),Color("48f3d2"),Color("e0a04a")]
	lit_windows = 0.55
	lamp_color = Color("ffc46b")
	street_color = Color("23263d")
	gate = Vector3(center_x(GATE_Z), 0.0, GATE_Z)
	keep_clear = [GLITCH_RING, OYNK_RING, CORE_Z, SOCKET_Z, SHUTTER_Z, SPRING_Z, HIGH_FROM, -26.0, -60.0] + SPARK_ROWS + DRONE_ZS
	begin_world("run_plant", false)
	build_track()
	build_gap_signs()
	build_rings()
	build_bridge()
	build_sparks()
	build_core()
	build_drones()
	build_spring()
	build_bonus()
	build_obstacles()
	build_yard()
	build_city(2027, 20.0, END_Z-6.0, func(z, side): return side < 0 and z < ROOF[0]+6.0 and z > ROOF[1]-4.0)
	build_plant_props()
	lamp_posts(14.0, GATE_Z+6.0, 9.0)
	bunting([-30.0, -88.0, -150.0, -214.0, -296.0, -312.0], [AMBER, CYAN, Color("ff9fff"), Color("7a8cff")])
	birds([Vector3(center_x(-4)+2.6,0.25,-4.0), Vector3(center_x(-120)-2.6,0.25,-120.0), Vector3(center_x(-262)+2.6,HIGH+0.25,-262.0)])
	cheer(Vector3(center_x(GATE_Z)-4.6, 0.0, GATE_Z-3.0), ["Penny","Nibbles","Porkchop"])
	steam([Vector3(-9,4,-40), Vector3(10,5,-110), Vector3(-10,6,-200), Vector3(9,6,-280)], Color(0.85,0.85,1.0,0.3))
	for part in [bridge, core, shutter, spring_pad, wall] + drones + turbines + arcs:
		live(part)
	for r in rings: live(r[0])
	for b in barrels: live(b[0])
	finish_world()
	for c in crates: (c as StaticBody3D).collision_layer = 0

func _ready():
	super._ready()
	select_hero(5)
	hud.update_display()
	if is_instance_valid(hud.pad):
		hud.pad.hide()
		hud.pad.set_process_input(false)
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(special_label)
	special_label.anchor_left = 1.0
	special_label.anchor_right = 1.0
	special_label.anchor_top = 1.0
	special_label.anchor_bottom = 1.0
	special_label.offset_left = -330
	special_label.offset_top = -150
	special_label.offset_right = -26
	special_label.offset_bottom = -70
	special_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	special_label.add_theme_font_size_override("font_size", 22)
	special_label.add_theme_color_override("font_color", Color("ffd166"))
	special_label.add_theme_color_override("font_outline_color", Color("1c1530"))
	special_label.add_theme_constant_override("outline_size", 8)
	special_label.hide()
	tint.color = Color(0.3, 0.5, 1.0, 0.28)
	tint.set_anchors_preset(Control.PRESET_FULL_RECT)
	tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tint.hide()
	layer.add_child(tint)

func underfoot() -> String:
	var p := hero.position
	if p.z < BRIDGE_GAP[0] and p.z > BRIDGE_GAP[1]: return "wood"
	if p.z < ROOF[0] and p.z > ROOF[1] and p.y > ROOF_Y - 0.6: return "wood"
	# On top of a crate.
	if p.y > ground(p.z) + 0.5 and p.y < ground(p.z) + 1.6: return "wood"
	if p.z > -8.0 or p.z < RAMP_TO: return "deck"
	return "metal"

func select_hero(i: int):
	var before = run_gait
	super.select_hero(i)
	RunnerGear.strip(hero, i)
	special_cool = 0.0
	# The walk stays on the pig for the menu and the tour levels. Here it runs.
	if gait: gait.active = false
	var rig := hero.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	run_gait = RunGait.new()
	run_gait.bind(rig, i)
	if is_instance_valid(before): run_gait.carry_on(before)

func pose_after_move(delta: float, distance: Vector3, floor_contact: bool, vertical: float):
	var speed := Vector2(distance.x, distance.z).length()/maxf(delta, 0.001)
	action_time = maxf(0.0, action_time-delta)
	if action_time <= 0:
		play_loop("Idle")
		anim.speed_scale = 1.0
	if run_gait:
		run_gait.sample(delta, speed, turn_rate, floor_contact, vertical, action_time > 0)

func play_action():
	# Nibbles' old move is a dive into a tunnel. On the run the propeller hat
	# lifts him instead, so his arms go up rather than down.
	if selected == 6 and level_started and not level_finished and respawn_delay <= 0:
		if anim.has_animation("Celebrate"):
			anim.speed_scale = 1.6
			anim.play("Celebrate", 0.08)
			action_time = 0.6
		after_action()
		return
	super.play_action()

func build_gap_signs():
	for g in [GAP_1] + HIGH_GAPS:
		var z: float = g[0] + 5.0
		city.signboard(world, Vector3(center_x(z)-3.6, ground(z)+2.2, z), "JUMP", 40, City.GOLD)
	var z0 := 12.0
	city.signboard(world, Vector3(center_x(z0)+3.4, 2.4, z0-2.0), "<  DODGE  >", 34, City.MINT)

func ring(z: float, pig: int, label: String, color: Color):
	var node := Node3D.new()
	world.add_child(node)
	node.position = Vector3(center_x(z), ground(z), z)
	var torus := TorusMesh.new()
	torus.inner_radius = 2.6
	torus.outer_radius = 2.95
	torus.rings = 28
	torus.ring_segments = 8
	var hoop := MeshInstance3D.new()
	hoop.mesh = torus
	hoop.material_override = soft(color, 2.2)
	hoop.rotation.x = PI/2
	hoop.position.y = 2.2
	node.add_child(hoop)
	var sign := city.signboard(node, Vector3(0, 5.5, 0), label, 48, color)
	rings.append([node, z, pig])

func build_rings():
	ring(GLITCH_RING, 2, "TAG IN:  GLITCH", Color("7a8cff"))
	ring(OYNK_RING, 0, "TAG IN:  OYNK", City.MINT)
	ring(NIBBLES_RING, 6, "TAG IN:  NIBBLES", Color("ff9f43"))
	ring(PORKCHOP_RING, 1, "TAG IN:  PORKCHOP", Color("ff7a5a"))

# ---------------------------------------------------------------- glitch

func build_bridge():
	# Glitch's zap: cables run along the rails to a bridge folded up at the far
	# side of the gap. A zap on the way in swings it down across the gap.
	var far_z: float = BRIDGE_GAP[1]
	world.add_child(bridge)
	bridge.position = Vector3(center_x(far_z), 0.0, far_z)
	var deck := Node3D.new()
	deck.name = "Deck"
	bridge.add_child(deck)
	var length: float = BRIDGE_GAP[0] - BRIDGE_GAP[1] + 0.8
	Chunky.place(deck, Chunky.rounded(Vector3(5.6, 0.4, length), 0.12, CYAN.darkened(0.15), Color("2bb39a"), Vector2.ZERO, 0.0, 0.0, 1), Vector3(0, -0.2, length*0.5), gloss)
	for i in range(int(length/1.2)):
		Chunky.place(deck, Chunky.rounded(Vector3(5.7, 0.08, 0.14), 0.03, AMBER, AMBER), Vector3(0, 0.02, 0.5 + i*1.2), paint)
	deck.rotation.x = -PI*0.45
	world.add_child(bridge_body)
	var cz: float = (BRIDGE_GAP[0] + BRIDGE_GAP[1])*0.5
	bridge_body.position = Vector3(center_x(cz), -0.2, cz)
	var hit := CollisionShape3D.new()
	hit.shape = BoxShape3D.new()
	hit.shape.size = Vector3(6.0, 0.4, length)
	bridge_body.add_child(hit)
	bridge_body.collision_layer = 0
	# The terminal beside the zap stretch, with a big screen.
	var tz := -63.0
	var term := Node3D.new()
	world.add_child(term)
	term.position = Vector3(center_x(tz)+4.2, 0.0, tz)
	Chunky.place(term, Chunky.rounded(Vector3(1.4,2.6,1.0),0.2,Color("3a4466"),Color("2d3350")), Vector3(0,1.3,0), paint)
	screen = city.signboard(term, Vector3(-0.72,1.9,0), "BRIDGE: OFF", 30, HOT)
	screen.rotation.y = -PI/2
	var cable_color := Color("7a8cff")
	for l: int in [-1, 1]:
		var cable := Chunky.rounded(Vector3(0.12, 0.12, ZAP_FROM - BRIDGE_GAP[1]), 0.05, cable_color, cable_color)
		Chunky.place(world, cable, Vector3(center_x(-70.0)+l*3.1, 0.1, (ZAP_FROM + BRIDGE_GAP[1])*0.5), glow(cable_color, 1.2))
	prompt = city.signboard(world, Vector3(center_x(-66.0)+0.8, 5.2, -66.0), "ZAP!   SPACE  /  SWIPE DOWN", 40, Color("9fb0ff"))
	prompt.hide()
	city.signboard(world, Vector3(center_x(-72.0), 2.6, -72.0), "BRIDGE OUT", 44, City.RED)

# ---------------------------------------------------------------- sparks

func build_sparks():
	for r in range(SPARK_ROWS.size()):
		var z: float = SPARK_ROWS[r]
		for l: int in [-1, 0, 1]:
			var live_lane: bool = l in SPARK_LIVE[r]
			var c: Color = City.RED if live_lane else City.MINT
			var m := soft(c, 1.8)
			spark_mats.append(m)
			var plate := MeshInstance3D.new()
			plate.mesh = Chunky.rounded(Vector3(LANE-0.2, 0.06, 2.2), 0.03, Color.WHITE, Color.WHITE)
			plate.material_override = m
			world.add_child(plate)
			plate.position = Vector3(lane_x(z, l), 0.04, z)
			if live_lane:
				var arc := Node3D.new()
				world.add_child(arc)
				arc.position = Vector3(lane_x(z, l), 0.5, z)
				for k in range(3):
					var bolt := MeshInstance3D.new()
					bolt.mesh = Chunky.rounded(Vector3(0.06,0.9,0.06),0.02,Color.WHITE,Color.WHITE)
					bolt.material_override = soft(Color("bff6ff"), 3.0)
					arc.add_child(bolt)
					bolt.position = Vector3(-0.5+k*0.5, 0, 0)
				arcs.append(arc)
	city.signboard(world, Vector3(center_x(-90.0)-3.6, 2.4, -90.0), "LIVE  FLOOR", 36, City.RED)

func spark_hit(pos: Vector3) -> bool:
	for r in range(SPARK_ROWS.size()):
		var z: float = SPARK_ROWS[r]
		if absf(pos.z - z) < 1.1 and pos.y < 0.45:
			for l: int in SPARK_LIVE[r]:
				if absf(pos.x - lane_x(z, l)) < LANE*0.5: return true
	return false

# ---------------------------------------------------------------- oynk

func build_core():
	world.add_child(core)
	core.position = Vector3(center_x(CORE_Z), 0.5, CORE_Z)
	orb(core, Vector3.ZERO, 0.5, HOT, 1.6)
	for k in range(3):
		var band := Chunky.place(core, Chunky.barrel(0.52,0.08,AMBER,AMBER,16), Vector3.ZERO, paint)
		band.rotation = Vector3(k*1.1, k*0.7, 0)
	city.rim(world, Vector3(center_x(CORE_Z), 0.05, CORE_Z+1.6), 0.9, City.MINT)
	city.signboard(world, Vector3(center_x(CORE_Z-3.0), 5.2, CORE_Z-3.0), "KICK!   SPACE  /  SWIPE DOWN", 40, City.MINT)
	for i in range(3):
		city.arrows(Vector3(center_x(CORE_Z+10.0-i*2.6), 0.06, CORE_Z+10.0-i*2.6), 0.0, City.MINT)
	# The socket and the shutter behind it.
	# The socket sits on top of the shutter's frame, well above the pig and the camera.
	var socket := Chunky.place(world, Chunky.barrel(0.8,0.5,Color("3a4466"),Color("2d3350"),20), Vector3(center_x(SHUTTER_Z), 5.25, SHUTTER_Z), paint)
	socket_light = orb(world, Vector3(center_x(SHUTTER_Z)+1.6, 5.4, SHUTTER_Z), 0.3, City.RED, 2.0).material_override
	world.add_child(shutter)
	shutter.position = Vector3(center_x(SHUTTER_Z), 0.0, SHUTTER_Z)
	for i in range(7):
		var c := Color("c84b4d") if i%2 else Color("e06a52")
		Chunky.place(shutter, Chunky.rounded(Vector3(6.2,0.5,0.3),0.12,c,Color("a83a40")), Vector3(0,0.3+i*0.52,0), paint)
	city.signboard(shutter, Vector3(0,2.0,0.2), "CORE  /  SOCKET", 40, City.MILK)
	for s: int in [-1,1]:
		Chunky.place(world, Chunky.rounded(Vector3(0.5,4.6,0.7),0.14,Color("2d3350"),Color("2d3350")), Vector3(center_x(SHUTTER_Z)+s*3.35,2.3,SHUTTER_Z), paint)
	Chunky.place(world, Chunky.rounded(Vector3(7.4,0.6,0.8),0.2,AMBER,AMBER.darkened(0.2)), Vector3(center_x(SHUTTER_Z),4.7,SHUTTER_Z), paint)

# ---------------------------------------------------------------- drones

func build_drones():
	for i in range(DRONE_ZS.size()):
		var d := Node3D.new()
		world.add_child(d)
		var z: float = DRONE_ZS[i]
		d.position = Vector3(lane_x(z, drone_lane(i)), 3.6, z)
		Chunky.place(d, Chunky.rounded(Vector3(1.2,0.6,0.9),0.26,Color("e8ecf8"),Color("8a9cc9")), Vector3.ZERO, gloss)
		orb(d, Vector3(0,0,0.46), 0.2, HOT, 3.0)
		for s: int in [-1,1]:
			city.rim(d, Vector3(s*1.0,0.3,0), 0.34, HOT)
		var cone := CylinderMesh.new()
		cone.top_radius = 0.15
		cone.bottom_radius = LANE*0.5
		cone.height = 3.3
		cone.radial_segments = 14
		cone.rings = 1
		var beam := MeshInstance3D.new()
		beam.mesh = cone
		var bm := soft(HOT, 1.5)
		bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		bm.albedo_color = Color(HOT.r, HOT.g, HOT.b, 0.28)
		bm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bm.cull_mode = BaseMaterial3D.CULL_DISABLED
		beam.material_override = bm
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		d.add_child(beam)
		beam.position = Vector3(0,-1.95,0)
		var spot := MeshInstance3D.new()
		spot.mesh = Chunky.rounded(Vector3(LANE-0.2, 0.04, 1.8), 0.02, Color.WHITE, Color.WHITE)
		spot.material_override = soft(HOT, 1.4)
		d.add_child(spot)
		spot.position = Vector3(0, -3.55, 0)
		drones.append(d)
		beams.append(beam)

# Each drone watches one lane and moves on every 1.5 s, in its own order.
func drone_lane(i: int) -> int:
	var orders := [[0, 1, -1, 0], [-1, 0, 1, 1], [1, -1, 0, -1]]
	var slot := int(floor(clock/1.5)) % 4
	return orders[i][slot]

func drone_warning() -> bool:
	return fmod(clock, 1.5) > 1.15

# ---------------------------------------------------------------- spring, bonus

func build_spring():
	world.add_child(spring_pad)
	spring_pad.position = Vector3(center_x(SPRING_Z), 0.0, SPRING_Z)
	Chunky.place(spring_pad, Chunky.rounded(Vector3(5.6,0.3,2.0),0.12,CYAN,Color("2bb39a")), Vector3(0,0.15,0), paint)
	for l: int in [-1,0,1]:
		Chunky.place(spring_pad, Chunky.barrel(0.22,0.3,AMBER,AMBER,10), Vector3(l*LANE,0.35,0), paint)
	city.signboard(world, Vector3(center_x(SPRING_Z), 1.8, SPRING_Z+0.6), "SPRING", 40, City.GOLD)
	var wall_z := HIGH_FROM
	for x: float in [-1.8, 1.8]:
		window(world, Vector3(center_x(wall_z)+x, 1.4, wall_z+0.62), Vector2(1.2,1.0), true)

func build_bonus():
	# The billboard roof over the left lane of the high catwalk.
	roof_body = StaticBody3D.new()
	world.add_child(roof_body)
	var length: float = ROOF[0] - ROOF[1]
	var cz: float = (ROOF[0] + ROOF[1])*0.5
	roof_body.position = Vector3(lane_x(cz, -1) - 0.4, ROOF_Y - 0.45, cz)
	var hit := CollisionShape3D.new()
	hit.shape = BoxShape3D.new()
	hit.shape.size = Vector3(2.6, 0.9, length)
	roof_body.add_child(hit)
	Chunky.place(roof_body, Chunky.rounded(Vector3(2.6,0.9,length),0.2,Color("b8c8f0"),Color("6a7aa8")), Vector3.ZERO, paint)
	for z: float in [ROOF[0]-2.0, ROOF[1]+2.0]:
		Chunky.place(world, Chunky.rounded(Vector3(0.5,ROOF_Y,0.5),0.14,Color("2d3350"),Color("2d3350")), Vector3(lane_x(z,-1)-1.6, ROOF_Y*0.5-1.0, z), paint)
	billboard(Vector3(lane_x(ROOF[1], -1)-0.4, ROOF_Y+4.7, ROOF[1]-0.5), "WHEN PIGS FLY", "(power permitting)", Color("e8f4ff"), Color("ff4d8a"), CYAN)
	place_wings(Vector3(lane_x(WINGS_Z, -1), 0.0, WINGS_Z))
	city.hide_fuse(Vector3(lane_x(-250.0, -1)-0.4, ROOF_Y, -250.0))
	# Energy along the flight up and over the roof.
	for k in range(5):
		var z := WINGS_Z - 5.0 - k*5.0
		city.pickup(Vector3(lane_x(z,-1), minf(ROOF_Y, 1.6+k*1.5), z) - Vector3.UP*0.76)

func build_obstacles():
	# Crates to smash (or bounce on), low pipes to jump, rolling barrels.
	var crate_spots := [[-10.0,-1],[-14.0,1],[-20.0,0],[-46.0,-1],[-46.0,1],[-133.0,-1],[-136.0,1],[-168.0,0],[-240.0,0],[-244.0,1],[-262.0,-1]]
	for c in crate_spots:
		crate(Vector3(lane_x(c[0], c[1]), ground(c[0]), c[0]), CYAN)
	for z: float in [-28.0, -122.0, -212.0, -264.0, -288.0]:
		pipe(z)
	build_wall()
	for spec in [[-1, -166.0], [1, -172.0], [0, -209.0], [-1, -277.0]]:
		barrel(spec[0], spec[1])
	# Energy in lanes to steer for.
	var energy := [[6.0,0],[2.0,0],[-2.0,0],[-6.0,1],[-24.0,-1],[-33.0,-1],[-48.0,0],[-60.0,-1],[-66.0,0],[-79.0,0],[-97.0,-1],[-104.0,-1],[-111.0,1],[-118.0,0],[-148.0,0],[-185.0,-1],[-216.0,1],[-234.0,1],[-248.0,0],[-258.0,1],[-306.0,0],[-312.0,0]]
	for e in energy:
		city.pickup(Vector3(lane_x(e[0], e[1]), ground(e[0]), e[0]))

func pipe(z: float):
	var y := ground(z)
	var node := Node3D.new()
	world.add_child(node)
	node.position = Vector3(center_x(z), y, z)
	var bar := Chunky.barrel(0.24, 6.0, Color("2d3350"), Color("2d3350"), 12)
	var p := Chunky.place(node, bar, Vector3(0,0.36,0), paint)
	p.rotation.z = PI/2
	for k in range(6):
		var stripe := Chunky.place(node, Chunky.barrel(0.26, 0.4, AMBER, AMBER, 12), Vector3(-2.5+k*1.0, 0.36, 0), paint)
		stripe.rotation.z = PI/2
	for s: int in [-1,1]:
		Chunky.place(node, Chunky.rounded(Vector3(0.3,0.5,0.3),0.08,Color("3a4466"),Color("3a4466")), Vector3(s*2.9,0.25,0), paint)
	pipes.append([z, y, node])

# Porkchop's brick wall across the catwalk: two smashes bring it down.
func build_wall():
	world.add_child(wall)
	var y := ground(WALL_Z)
	wall.position = Vector3(center_x(WALL_Z), y, WALL_Z)
	var brick := Chunky.rounded(Vector3(0.72, 0.36, 0.5), 0.06, Color("c0603f"), Color("9a4a30"), Vector2.ZERO, 0.0, 0.0, 1)
	var dark := Chunky.rounded(Vector3(0.72, 0.36, 0.5), 0.06, Color("a8523a"), Color("84402c"), Vector2.ZERO, 0.0, 0.0, 1)
	for row in range(8):
		var shift := 0.38 if row % 2 else 0.0
		for col in range(8):
			var x := -2.8 + col*0.76 + shift
			if x > 2.9: continue
			var b := Chunky.place(wall, brick if (row*3+col)%4 else dark, Vector3(x, 0.2 + row*0.38, 0), paint)
			bricks.append(b)
	for s: int in [-1, 1]:
		Chunky.place(wall, Chunky.rounded(Vector3(0.5, 3.4, 0.7), 0.12, Color("5a4038"), Color("4a3028")), Vector3(s*3.15, 1.7, 0), paint)
	city.signboard(world, Vector3(center_x(WALL_Z+3.0)+3.4, y+2.6, WALL_Z+3.0), "SMASH IT TWICE!", 34, Color("ff9a6a"))

func wall_up() -> bool:
	return wall_hits < 2

func smash_wall():
	wall_hits += 1
	wall_ready = 0.35
	cues.cue("smash")
	cues.cue("crate")
	if wall_hits == 1:
		# First hit: cracks, and a few bricks knocked loose.
		var k := 0
		for b in bricks:
			k += 1
			if k % 4 == 0 and b.visible:
				throw(b, Vector3(randf_range(-2.0, 2.0), randf_range(1.5, 4.0), randf_range(-5.0, -2.0)))
		fx.fire(wall.global_position + Vector3(0, 1.4, 0.4), 20, 2.4, true)
		tell("CRACK!   Once more!")
	else:
		# Second hit: the whole wall comes down in tumbling bricks and dust.
		for b in bricks:
			if b.visible and not b.has_meta("thrown"):
				throw(b, Vector3(randf_range(-3.0, 3.0), randf_range(1.0, 5.0), randf_range(-9.0, -3.0)))
		fx.fire(wall.global_position + Vector3(0, 1.2, 0.4), 30, 3.2, true)
		dust(wall.global_position + Vector3(0, 0.6, 0))
		tell("THE WALL'S DOWN!")
		energy_tokens += 10

func throw(node: Node3D, velocity: Vector3):
	# Moves a piece out of the baked wall into free flight.
	node.set_meta("thrown", true)
	var at := node.global_transform
	node.get_parent().remove_child(node)
	world.add_child(node)
	node.global_transform = at
	debris.append([node, velocity, Vector3(randf_range(-8,8), randf_range(-8,8), randf_range(-8,8)), 1.6])

func dust(at: Vector3):
	var puff := CPUParticles3D.new()
	add_child(puff)
	puff.position = at
	puff.one_shot = true
	puff.explosiveness = 0.85
	puff.amount = 28
	puff.lifetime = 1.2
	puff.direction = Vector3.UP
	puff.spread = 80.0
	puff.initial_velocity_min = 1.5
	puff.initial_velocity_max = 3.5
	puff.gravity = Vector3(0, 0.3, 0)
	puff.scale_amount_min = 1.2
	puff.scale_amount_max = 2.4
	puff.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	puff.emission_box_extents = Vector3(2.8, 1.2, 0.3)
	var q := QuadMesh.new()
	q.size = Vector2.ONE*0.9
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_texture = look.puff_texture()
	m.albedo_color = Color(0.85, 0.7, 0.6, 0.55)
	q.material = m
	puff.mesh = q
	puff.emitting = true
	effects.append([puff, 0.0, 1.6, "dust"])

func barrel(l: int, z: float):
	var node := Node3D.new()
	world.add_child(node)
	node.position = Vector3(lane_x(z, l), ground(z)+0.45, z)
	var body := Chunky.place(node, Chunky.barrel(0.45, 0.9, Color("e06a52"), Color("c84b4d"), 14), Vector3.ZERO, paint)
	body.rotation.z = PI/2
	for s: float in [-0.3, 0.3]:
		var band := Chunky.place(node, Chunky.barrel(0.47, 0.08, AMBER, AMBER, 14), Vector3(s,0,0), paint)
		band.rotation.z = PI/2
	barrels.append([node, l, z, -1.0])

# Where a barrel is now: it starts rolling toward the pig once the pig is close.
func barrel_z(b: Array) -> float:
	if b[3] < 0.0: return b[2]
	return b[2] + (clock - b[3])*3.2

func build_yard():
	finish_arch(gate, AMBER, CYAN)
	var hall := Chunky.rounded(Vector3(16.0,10.0,6.0), 0.6, Color("4d5a88"), Color("3e4a78"), Vector2(0.3,0.0), 0.04, 0.03, 31)
	Chunky.place(world, hall, Vector3(center_x(GATE_Z), 5.0, END_Z-4.0), paint)
	Chunky.place(world, Chunky.rounded(Vector3(16.8,1.0,6.6),0.4,HOT,Color("d93355")), Vector3(center_x(GATE_Z)+0.3,10.3,END_Z-4.0), paint)
	city.signboard(world, Vector3(center_x(GATE_Z), 7.6, END_Z-0.9), "OYNKOPOLIS POWER", 80, City.MINT)

func build_plant_props():
	for at: Vector3 in [Vector3(-7.2,1.0,-16.0), Vector3(7.6,1.0,-58.0), Vector3(-7.6,1.0,-130.0), Vector3(7.8,HIGH,-244.0), Vector3(-7.4,HIGH,-280.0)]:
		var coil := Node3D.new()
		world.add_child(coil)
		coil.position = at + Vector3(center_x(at.z), 0, 0)
		Chunky.place(coil, Chunky.barrel(0.3,2.6,Color("3a4466"),Color("2d3350"),12), Vector3(0,1.3,0), paint)
		for k in range(5):
			Chunky.place(coil, Chunky.barrel(0.42-k*0.03,0.12,AMBER,AMBER,14), Vector3(0,0.5+k*0.42,0), paint)
		coils.append(orb(coil, Vector3(0,2.9,0), 0.42, CYAN, 2.2).material_override)
	for at: Vector3 in [Vector3(9.0,-0.5,-34.0), Vector3(-9.0,0.5,-96.0), Vector3(9.2,0.5,-150.0), Vector3(-9.0,2.0,-270.0)]:
		var t := Node3D.new()
		world.add_child(t)
		t.position = at + Vector3(center_x(at.z), 0, 0)
		var body := Chunky.place(t, Chunky.barrel(1.6,1.2,Color("56668f"),Color("3a4466"),20), Vector3.ZERO, paint)
		body.rotation.z = PI/2
		var fan := Node3D.new()
		t.add_child(fan)
		fan.position.x = 0.7*signf(-at.x)
		for k in range(4):
			var blade := Chunky.place(fan, Chunky.rounded(Vector3(0.12,2.6,0.5),0.05,AMBER,AMBER.darkened(0.2)), Vector3.ZERO, paint)
			blade.rotation.x = k*PI/4
		turbines.append(fan)
	for at: Vector3 in [Vector3(-24,0,-60), Vector3(26,0,-120), Vector3(-26,0,-190), Vector3(24,0,-260), Vector3(-22,0,-330)]:
		var h := 26.0
		Chunky.place(world, Chunky.barrel(1.6,h,Color("46406e"),Color("36305a"),14), at+Vector3.UP*(h*0.5-6.0), paint_far)
		for k in range(3):
			Chunky.place(world, Chunky.barrel(1.68,1.0,HOT,HOT.darkened(0.2),14), at+Vector3.UP*(4.0+k*6.0), paint_far)
		beacons.append(orb(world, at+Vector3.UP*(h-5.6), 0.35, HOT, 3.0).material_override)
	for at: Vector3 in [Vector3(-40,0,-100), Vector3(38,0,-210)]:
		var tower := Chunky.rounded(Vector3(14,22,14), 5.0, Color("3a3560"), Color("2b2a4d"), Vector2.ZERO, 0.3, 0.0, 5, 0, [Vector3.DOWN])
		Chunky.place(world, tower, at+Vector3.UP*5.0, paint_far)
	steam([Vector3(-40,16.5,-100), Vector3(38,16.5,-210)], Color(0.8,0.8,1.0,0.25))

# ---------------------------------------------------------------- running

func begin_level():
	super.begin_level()
	pace = RUN_SPEED
	hold_left = 0.0

func travel(dt: float):
	var z := hero.position.z
	var speed := 0.0
	if level_started and not level_finished and hold_left <= 0.0:
		speed = RUN_SPEED*(0.5 if slow_left > 0.0 else 1.0)
	pace = lerpf(pace, speed, 1.0-exp(-6.0*dt))
	var goal_x := lane_x(z, lane)
	var x := hero.position.x
	var nx := lerpf(x, goal_x, 1.0-exp(-14.0*dt))
	var vx := (nx - x)/maxf(dt, 0.0001)
	hero.position.x = nx
	hero.position.z -= pace*dt
	# The brick wall holds the run until Porkchop has smashed it down.
	if wall_up() and hero.position.z < WALL_Z + 0.9 and hero.position.z > WALL_Z - 0.6 and hero.position.y < ground(WALL_Z) + WALL_TOP:
		hero.position.z = WALL_Z + 0.9
		pace = 0.0
	move_velocity = Vector3(vx, 0, -pace)
	var yaw: float = atan2(vx*0.35 + (center_x(z-3.0)-center_x(z))*pace/3.0*0.6, -maxf(pace, 0.5))
	var diff := angle_difference(hero.rotation.y, yaw)
	var angle := clampf(diff*(1.0-exp(-18.0*dt)), -12.0*dt, 12.0*dt)
	hero.rotation.y += angle
	turn_rate = angle/maxf(0.001, dt)

func change_lane(way: int):
	if not level_started or level_finished or respawn_delay > 0: return
	var next := clampi(lane + way, -1, 1)
	if next != lane:
		lane = next
		cues.cue("swoosh")

func act():
	if not level_started or level_finished or respawn_delay > 0: return
	play_action()

func after_action():
	spin_left = 0.45
	var pos := hero.position
	# At the brick wall Porkchop's smash goes into the wall: two of them bring it down.
	if selected == 1 and wall_up() and pos.z < WALL_Z + 2.8 and pos.z > WALL_Z - 0.5 and pos.y < ground(WALL_Z) + WALL_TOP:
		if wall_ready <= 0.0:
			smash_wall()
			wave(pos + Vector3(0, 0.08, 0), Color("ff9a6a"), 3.6, 0.45, false)
		return
	if special_cool <= 0.0:
		special(pos)
		special_cool = COOLDOWN[selected]
	# Smash crates and barrels just ahead in the same lane.
	for c in crates:
		var body: StaticBody3D = c
		if body.visible and absf(body.position.x - pos.x) < 1.1 and body.position.z < pos.z + 0.8 and body.position.z > pos.z - 3.6 and absf(body.position.y - pos.y - 0.45) < 1.2:
			break_crate(body, true)
	for b in barrels:
		var node: Node3D = b[0]
		if node.visible and absf(node.position.x - pos.x) < 1.1 and node.position.z < pos.z + 0.8 and node.position.z > pos.z - 3.6:
			node.visible = false
			energy_tokens += 5
			fx.fire(node.position, 14, 1.8, true)
			cues.cue("crate")
	# Glitch zaps the bridge down anywhere along the zap stretch.
	if selected == 2 and not zapped and pos.z < ZAP_FROM and pos.z > BRIDGE_GAP[0]:
		zapped = true
		step = maxi(step, 1)
		bridge_body.collision_layer = 1
		screen.text = "BRIDGE: ON"
		screen.modulate = City.MINT
		cues.cue("power")
		fx.fire(pos + Vector3.UP*1.2, 20, 2.4, true)
		tell("ZAP!   The bridge swings down")
	# Oynk kicks the core into its socket on the way past.
	if selected == 0 and kicked == 0.0 and pos.z < CORE_Z + 4.5 and pos.z > CORE_Z - 0.6 and absf(pos.x - core.position.x) < 1.3:
		kicked = 0.001
		cues.cue("kick")
		tell("GOAL!   The shutter is lifting")

# ---------------------------------------------------------------- specials

func special(pos: Vector3):
	match selected:
		0: rocket_kick(pos)
		1: ground_smash(pos)
		2: blink(pos)
		3: spring_pad_drop(pos)
		4: sound_blast(pos)
		5: magnet(pos)
		6: propeller(pos)
		7: slow_down(pos)

# The things a special can hit: crates, barrels and pipes still standing.
func obstacles_near(pos: Vector3, ahead: float, half_width: float, behind := 0.8) -> Array:
	var out := []
	for c in crates:
		var b: StaticBody3D = c
		if b.visible and b.position.z < pos.z + behind and b.position.z > pos.z - ahead and absf(b.position.x - pos.x) < half_width and absf(b.position.y - pos.y) < 2.0:
			out.append(b)
	for br in barrels:
		var n: Node3D = br[0]
		if n.visible and n.position.z < pos.z + behind and n.position.z > pos.z - ahead and absf(n.position.x - pos.x) < half_width:
			out.append(n)
	for p in pipes:
		var n: Node3D = p[2]
		if n.visible and p[0] < pos.z + behind and p[0] > pos.z - ahead:
			out.append(n)
	return out

func knock(n: Node3D, velocity: Vector3):
	# Sends one obstacle flying off the path; it no longer gets in the way.
	if n is StaticBody3D:
		(n as StaticBody3D).collision_layer = 0
	var ghost := n.duplicate() as Node3D
	n.visible = false
	world.add_child(ghost)
	ghost.global_transform = n.global_transform
	ghost.visible = true
	debris.append([ghost, velocity, Vector3(randf_range(-9,9), randf_range(-9,9), randf_range(-9,9)), 1.4])
	energy_tokens += 5
	cues.cue("crate")

func rocket_kick(pos: Vector3):
	# Oynk: the nearest obstacle ahead in this lane goes flying, with a fiery trail.
	var hit: Node3D = null
	for n in obstacles_near(pos, 7.0, 1.1):
		if hit == null or n.position.z > hit.position.z: hit = n
	var ball := orb(self, pos + Vector3(0, 0.7, -0.8), 0.32, Color("ff9a3c"), 3.0)
	debris.append([ball, Vector3(0, 1.5, -26.0), Vector3.ZERO, 0.5])
	trail(ball, Color("ff9a3c"))
	if hit:
		knock(hit, Vector3(randf_range(-3, 3), 9.0, -18.0))
		tell("ROCKET KICK!")
	else:
		tell("ROCKET KICK!")
	fx.fire(pos + Vector3(0, 0.6, -0.8), 18, 2.2, true)

func ground_smash(pos: Vector3):
	# Porkchop: a shockwave round his feet shatters everything close by.
	# At the brick wall it takes two smashes to bring it down.
	var n_hit := 0
	for n in obstacles_near(pos, 4.5, 4.0, 2.5):
		var away: Vector3 = (n.position - pos)
		away.y = 0
		knock(n, away.normalized()*7.0 + Vector3(0, 7.0, -4.0))
		n_hit += 1
	wave(pos + Vector3(0, 0.08, 0), Color("ff9a6a"), 3.6, 0.45, false)
	fx.fire(pos, 24, 2.6, true)
	tell("GROUND SMASH!" if n_hit == 0 else "GROUND SMASH!   %d smashed" % n_hit)

func blink(pos: Vector3):
	# Glitch: a blink 5 m ahead, through whatever is in the way, in a burst of pixels.
	pixels(pos + Vector3(0, 0.9, 0))
	var to := pos + Vector3(0, 0, -5.0)
	to.x = lane_x(to.z, lane)
	to.y = maxf(pos.y, ground(to.z))
	walker.position = to
	hero.position = to
	hero.reset_physics_interpolation()
	invincible = maxf(invincible, 0.45)
	pixels(to + Vector3(0, 0.9, 0))
	tell("PIXEL BLINK!")

func spring_pad_drop(pos: Vector3):
	# Penny: throws down a spring pad and takes a giant leap off it.
	var pad := Node3D.new()
	world.add_child(pad)
	pad.position = Vector3(pos.x, ground(pos.z) + 0.02, pos.z - 0.4)
	Chunky.place(pad, Chunky.rounded(Vector3(1.3, 0.22, 1.3), 0.1, Color("ffd166"), Color("e0a83a")), Vector3(0, 0.11, 0), paint)
	for k in range(3):
		Chunky.place(pad, Chunky.barrel(0.16, 0.08, Color("3a4466"), Color("3a4466"), 10), Vector3(-0.4 + k*0.4, 0.26, 0), paint)
	effects.append([pad, 0.0, 1.6, "pad"])
	walker.velocity.y = 12.0
	jumping = true
	on_ground = false
	cues.cue("spring")
	fx.fire(pos, 14, 1.8, true)
	tell("SPRING PAD!")

func sound_blast(pos: Vector3):
	# Snort: a sound blast rolls up the path and clears it, drones included.
	var n_hit := 0
	for n in obstacles_near(pos, 11.0, 4.0):
		knock(n, Vector3(randf_range(-4, 4), 6.0, -14.0))
		n_hit += 1
	for i in range(drones.size()):
		if DRONE_ZS[i] < pos.z and DRONE_ZS[i] > pos.z - 12.0:
			var d := drones[i]
			d.set_meta("blasted", clock)
	for k in range(3):
		wave(pos + Vector3(0, 1.0, -1.0), [Color("ff7ad9"), Color("c48cff"), Color("54efcc")][k], 6.0, 0.6, true, k*0.08)
	fx.fire(pos + Vector3(0, 1.0, -1.0), 20, 2.4, true)
	cues.cue("drum_push")
	tell("SOUND BLAST!" if n_hit == 0 else "SOUND BLAST!   %d cleared" % n_hit)

func slow_down(pos: Vector3):
	# Grumble: time slows to half for a moment, so everything is easy to read.
	slow_time = 2.0
	Engine.time_scale = 0.5
	for k in range(3):
		wave(pos + Vector3(0, 1.2, 0), Color("9fd0ff"), 5.0, 0.9, true, k*0.25)
	cues.cue("rewind")
	fx.fire(pos + Vector3(0, 1.0, 0), 18, 2.0, true)
	tell("SLOW TIME!")

func wave(at: Vector3, color: Color, reach: float, life: float, forward: bool, delay := 0.0):
	var torus := TorusMesh.new()
	torus.inner_radius = 0.82
	torus.outer_radius = 1.0
	torus.rings = 28
	torus.ring_segments = 6
	var w := MeshInstance3D.new()
	w.mesh = torus
	var m := soft(color, 2.4)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	w.material_override = m
	w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if forward: w.rotation.x = PI/2
	add_child(w)
	w.position = at
	w.set_meta("origin", at)
	w.set_meta("reach", reach)
	effects.append([w, -delay, life, "blast" if forward else "ring"])

func pixels(at: Vector3):
	var burst := CPUParticles3D.new()
	add_child(burst)
	burst.position = at
	burst.one_shot = true
	burst.explosiveness = 1.0
	burst.amount = 40
	burst.lifetime = 0.55
	burst.spread = 180.0
	burst.initial_velocity_min = 2.0
	burst.initial_velocity_max = 5.0
	burst.gravity = Vector3.ZERO
	burst.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	burst.emission_sphere_radius = 0.5
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE*0.12
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	cube.material = m
	burst.mesh = cube
	var g := Gradient.new()
	g.set_color(0, Color("48f3d2"))
	g.add_point(0.5, Color("7a8cff"))
	g.set_color(1, Color("ff4fa3"))
	burst.color_initial_ramp = g
	burst.emitting = true
	effects.append([burst, 0.0, 0.8, "pixels"])

func trail(node: Node3D, color: Color):
	var sparks := CPUParticles3D.new()
	node.add_child(sparks)
	sparks.amount = 24
	sparks.lifetime = 0.35
	sparks.local_coords = false
	sparks.spread = 30.0
	sparks.direction = Vector3(0, 0, 1)
	sparks.initial_velocity_min = 1.0
	sparks.initial_velocity_max = 2.5
	sparks.gravity = Vector3.ZERO
	var q := QuadMesh.new()
	q.size = Vector2.ONE*0.35
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_texture = look.puff_texture()
	m.albedo_color = color
	q.material = m
	sparks.mesh = q

func magnet(pos: Vector3):
	# Truffle: every energy pickup nearby flies in.
	var count := 0
	for item in city.pickups:
		var m := item as Node3D
		if m.visible and m.position.z < pos.z + 4.0 and m.position.z > pos.z - 16.0 and absf(m.position.x - pos.x) < 6.5 and absf(m.position.y - pos.y) < 6.0:
			var already := false
			for q in pulled:
				if q[0] == m: already = true
			if not already:
				pulled.append([m, m.position, 0.0])
				count += 1
	for k in range(3):
		var torus := TorusMesh.new()
		torus.inner_radius = 0.5
		torus.outer_radius = 0.62
		torus.rings = 20
		torus.ring_segments = 6
		var ringm := MeshInstance3D.new()
		ringm.mesh = torus
		var mat := soft(City.RED if k%2 == 0 else Color("e8ecf4"), 2.4)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ringm.material_override = mat
		ringm.rotation.x = PI/2
		ringm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ringm)
		ringm.position = pos + Vector3(0, 1.0, -1.0)
		effects.append([ringm, -k*0.09, 0.55, "magnet"])
	fx.fire(pos + Vector3(0,1.0,-0.6), 16, 2.0, true)
	cues.cue("magpull")
	tell("MAGNET!   %d energy pulled in" % count if count > 0 else "MAGNET!")

func propeller(pos: Vector3):
	# Nibbles: the hat spins up and lifts him over whatever is ahead.
	walker.velocity.y = maxf(walker.velocity.y, 8.2)
	jumping = true
	on_ground = false
	hover_left = 0.8
	cues.cue("flap")
	for k in range(2):
		var swirl := CPUParticles3D.new()
		add_child(swirl)
		swirl.position = pos + Vector3(0, 0.1, 0)
		swirl.one_shot = true
		swirl.explosiveness = 0.9
		swirl.amount = 18
		swirl.lifetime = 0.6
		swirl.direction = Vector3.DOWN
		swirl.spread = 70.0
		swirl.initial_velocity_min = 2.0
		swirl.initial_velocity_max = 4.0
		swirl.gravity = Vector3.ZERO
		var q := QuadMesh.new()
		q.size = Vector2.ONE*0.5
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.albedo_texture = look.puff_texture()
		m.albedo_color = Color(1.0, 0.95, 0.85, 0.6)
		q.material = m
		swirl.mesh = q
		swirl.emitting = true
		effects.append([swirl, 0.0, 1.0, "swirl"])
	tell("PROPELLER HOP!")

func tick_specials(dt: float):
	special_cool = maxf(0.0, special_cool - dt)
	wall_ready = maxf(0.0, wall_ready - dt)
	if slow_time > 0.0:
		slow_time = maxf(0.0, slow_time - dt)
		if slow_time == 0.0: Engine.time_scale = 1.0
	if hover_left > 0.0:
		hover_left = maxf(0.0, hover_left - dt)
		# Float on the spinning hat: most of gravity is cancelled for a moment.
		walker.velocity.y += 13.0*dt
	if rotor and hover_left > 0.0: rotor.boost = 0.2
	for q in pulled:
		q[2] += dt
	var keep := []
	for q in pulled:
		var m: Node3D = q[0]
		if not m.visible: continue
		if q[2] >= 0.32:
			m.visible = false
			energy_tokens += 5
			fx.fire(hero.position + Vector3.UP, 5, 1.2)
			cues.cue("pickup")
		else:
			keep.append(q)
	pulled = keep

func break_crate(body: StaticBody3D, smashed: bool):
	body.visible = false
	fx.fire(body.position, 16, 1.9, true)
	cues.cue("crate")
	if smashed:
		energy_tokens += 5
		cues.cue("pickup")

func tick_course(dt: float):
	super.tick_course(dt)
	tick_specials(dt)
	hold_left = maxf(0.0, hold_left - dt)
	slow_left = maxf(0.0, slow_left - dt)
	spin_left = maxf(0.0, spin_left - dt)
	var pos := hero.position
	# Crew rings tag a pig in.
	for r in rings:
		if absf(pos.z - r[1]) < 0.6 and selected != r[2] and pos.y < ground(r[1]) + 3.0:
			select_hero(r[2])
			fx.fire(pos + Vector3.UP, 18, 2.0, true)
			cues.cue("relay")
			tell("TAG!   " + NAMES[r[2]] + " is in")
	if kicked > 0.0 and kicked < 1.0:
		kicked = minf(1.0, kicked + dt/0.7)
		var from := Vector3(center_x(CORE_Z), 0.5, CORE_Z)
		var to := Vector3(center_x(SHUTTER_Z), 6.0, SHUTTER_Z)
		var p := from.lerp(to, kicked)
		p.y += sin(PI*kicked)*3.0
		core.position = p
		if kicked >= 1.0:
			step = maxi(step, 2)
			socket_light.albedo_color = City.MINT
			socket_light.emission = City.MINT
			cues.cue("plate")
			save_at(Vector3(lane_x(SHUTTER_Z-4.0, 0), 0.0, SHUTTER_Z-4.0))
	shutter_open = minf(1.0, shutter_open + dt*1.6) if kicked >= 1.0 else 0.0
	# Barrels start rolling toward the pig when it comes within 26 m.
	for b in barrels:
		if b[3] < 0.0 and pos.z - b[2] < 26.0 and pos.z > b[2]:
			b[3] = clock
	for i in range(drones.size()):
		drones[i].position.x = lerpf(drones[i].position.x, lane_x(DRONE_ZS[i], drone_lane(i)), 1.0-exp(-10.0*dt))

func after_move():
	super.after_move()
	if respawn_delay > 0: return
	var pos := hero.position
	var floor_y := ground(pos.z)
	# Falling well below the deck ends the run at once, so a miss reads quickly.
	if pos.y < floor_y - 2.2 and fly_left <= 0.0:
		die("Missed the jump", true)
		return
	for c in crates:
		var body: StaticBody3D = c
		if not body.visible: continue
		var d := body.position - pos
		if absf(d.x) < 0.8 and absf(d.z) < 0.6:
			if pos.y > body.position.y + 0.2 and walker.velocity.y < 0.0:
				# Landing on a crate bounces the pig, like a spring.
				walker.velocity.y = 7.0
				jumping = true
				break_crate(body, true)
			elif pos.y < body.position.y + 0.3:
				if spin_left > 0.0:
					break_crate(body, true)
				else:
					break_crate(body, false)
					slow_left = 0.5
					tell("Bonk!   Smash crates with Space or swipe down")
	for p in pipes:
		if (p[2] as Node3D).visible and absf(pos.z - p[0]) < 0.45 and pos.y < p[1] + 0.5 and invincible <= 0.0:
			die("Tripped on a pipe. Jump it!")
			return
	if spark_hit(pos) and invincible <= 0.0:
		die("Zapped by the live floor")
		return
	for b in barrels:
		var node: Node3D = b[0]
		if node.visible and invincible <= 0.0 and absf(pos.z - node.position.z) < 0.8 and absf(pos.x - node.position.x) < 0.9 and pos.y < node.position.y + 0.35:
			if spin_left > 0.0:
				node.visible = false
				energy_tokens += 5
				fx.fire(node.position, 14, 1.8, true)
				cues.cue("crate")
			else:
				die("Flattened by a barrel")
				return
	for i in range(drones.size()):
		var z: float = DRONE_ZS[i]
		var blasted: bool = drones[i].has_meta("blasted") and clock - float(drones[i].get_meta("blasted")) < 2.5
		if not blasted and absf(pos.z - z) < 0.8 and absf(pos.x - lane_x(z, drone_lane(i))) < LANE*0.5 and pos.y < 2.4 and invincible <= 0.0:
			die("Spotted by the drone")
			return
	if absf(pos.z - SHUTTER_Z) < 0.5 and shutter_open < 0.7 and pos.y < 3.0:
		die("The shutter's down. Oynk kicks the core to lift it")
		return
	if absf(pos.z - SPRING_Z) < 1.0 and on_ground and pos.y < 0.6:
		walker.velocity.y = 11.6
		jumping = true
		on_ground = false
		spring_squash = 1.0
		cues.cue("spring")
		fx.fire(pos, 10, 1.6)
	if absf(pos.z - (HIGH_FROM+0.3)) < 0.5 and pos.y < HIGH - 0.3:
		die("Bounce on the spring to reach the catwalk")
		return
	if step < 3 and on_ground and pos.y > HIGH - 0.2 and pos.z < HIGH_FROM:
		step = 3
		save_at(Vector3(lane_x(HIGH_FROM-6.0, 0), HIGH, HIGH_FROM-6.0))
		cues.cue("relay")
	# Checkpoints along the run.
	for cp: float in [-30.0, -48.0, -88.0, -120.0, -165.0, -205.0, -238.0, -262.0, -290.0]:
		if checkpoint.z > cp and pos.z < cp and on_ground:
			save_at(Vector3(lane_x(cp, 0), ground(cp), cp))

func _exit_tree():
	Engine.time_scale = 1.0
	super._exit_tree()

func recover_course():
	super.recover_course()
	slow_time = 0.0
	Engine.time_scale = 1.0
	lane = 0
	hold_left = 0.7
	slow_left = 0.0
	# The zap stretch and the kick reset when the pig comes back before them.
	if checkpoint.z > ZAP_FROM and zapped:
		zapped = false
		bridge_body.collision_layer = 0
		screen.text = "BRIDGE: OFF"
		screen.modulate = HOT
	if checkpoint.z > CORE_Z and kicked > 0.0 and kicked < 1.0:
		kicked = 0.0
		core.position = Vector3(center_x(CORE_Z), 0.5, CORE_Z)
	for b in barrels:
		if b[2] < checkpoint.z:
			b[3] = -1.0
			(b[0] as Node3D).visible = true
	for c in crates:
		var body: StaticBody3D = c
		if body.position.z < checkpoint.z and not body.visible:
			body.visible = true
	if checkpoint.z > WALL_Z and wall_hits < 2:
		wall_hits = 0
	# Pigs tagged after the checkpoint hand back to the one tagged before it.
	var who := 5
	for r in rings:
		if r[1] > checkpoint.z: who = r[2]
	if selected != who: select_hero(who)

func target() -> Vector3:
	var z := hero.position.z - 12.0
	return Vector3(center_x(z), ground(z), z)

func hint() -> String:
	var flying := super.hint()
	if flying != "": return flying
	var z := hero.position.z
	if not level_started: return ""
	if z > 0.0: return "The pig runs by itself. Left / Right or swipe to dodge. Tap or J to jump."
	if z > GLITCH_RING: return "Run through the Glitch ring to tag Glitch in."
	if z > BRIDGE_GAP[0] and not zapped: return "Zap now!  Space or swipe down. The bridge is out ahead." if selected == 2 else "Tag Glitch in at the ring."
	if z > SPARK_ROWS[-1] - 2.0 and z < BRIDGE_GAP[1]: return "Red plates are live. Switch lanes onto the mint ones."
	if z > OYNK_RING: return "Smash crates with Space or swipe down."
	if z > CORE_Z - 1.0 and kicked == 0.0: return "Middle lane, then kick the core!  Space or swipe down."
	if z > SPRING_Z: return "The drones watch one lane each. Go where the light isn't."
	if z > WALL_Z - 1.0 and wall_up() and z < PORKCHOP_RING: return "Smash the wall twice!  Space or swipe down." if selected == 1 else "Only Porkchop (2) can smash the wall."
	if z > HIGH_TO: return "High catwalk. Jump the gaps and smash through."
	return "Down into the exit yard!"

func frame(dt: float, snap: bool):
	var pos := hero.position
	var flying := fly_left > 0.0
	var floor_y := maxf(pos.y, ground(pos.z)) if not flying else pos.y
	# Up in the air or on the billboard roof, look out ahead rather than down.
	var aloft := flying or pos.y > ground(pos.z) + 2.0
	var behind := pos.z + 5.8
	var ahead := pos.z - (12.0 if aloft else 9.0)
	var dest := Vector3(lerpf(center_x(behind), pos.x, 0.55), floor_y*0.8 + pos.y*0.2 + (2.6 if aloft else 3.0), behind)
	var look_y := floor_y + 0.9 if aloft else ground(ahead)*0.6 + floor_y*0.4 + 0.8
	var look_at := Vector3(lerpf(center_x(ahead), pos.x, 0.4 if not aloft else 0.7), look_y, ahead)
	if snap:
		camera_goal = dest
		camera_lead = look_at
	else:
		camera_goal = camera_goal.lerp(dest, 1.0-exp(-8.0*dt))
		camera_lead = camera_lead.lerp(look_at, 1.0-exp(-8.0*dt))
	camera.position = camera_goal
	camera.look_at(camera_lead)
	camera.far = 160.0
	# Keep the far skyline, moon and clouds ahead however far the pig has run.
	# They were laid out for a short level, so they move 90 m closer as well.
	for part in look.sky_parts: part.position.z = camera.position.z + 90.0
	if not snap: camera.fov = lerpf(camera.fov, 66.0 + 4.0*clampf(pace/RUN_SPEED, 0.0, 1.0), 1.0-exp(-3.0*dt))

func _process(delta):
	super._process(delta)
	if not is_inside_tree(): return
	surface_kind = underfoot()
	var t := smooth_clock()
	var deck := bridge.get_node("Deck") as Node3D
	deck.rotation.x = lerpf(deck.rotation.x, 0.0 if zapped else -PI*0.45, 1.0-exp(-5.0*delta))
	prompt.visible = selected == 2 and not zapped and hero.position.z < ZAP_FROM + 8.0 and hero.position.z > BRIDGE_GAP[0]
	prompt.modulate.a = 0.6 + 0.4*sin(t*12.0)
	shutter.position.y = lerpf(shutter.position.y, 4.6*shutter_open, 1.0-exp(-8.0*delta))
	if kicked == 0.0: core.rotation.y = t*2.0
	for i in range(drones.size()):
		var d := drones[i]
		d.position.y = 3.6 + 0.12*sin(t*5.0 + i)
		# Once the pig is past, the drone moves off so the camera never runs into it.
		d.visible = hero.position.z > DRONE_ZS[i] - 0.5
		beams[i].visible = not drone_warning() or fmod(t*10.0, 1.0) < 0.5
	for b in barrels:
		var node: Node3D = b[0]
		if b[3] >= 0.0:
			var z: float = b[2] + (t - b[3])*3.2
			node.position = Vector3(lane_x(z, b[1]), ground(z)+0.45, z)
			node.rotation.x = (z - b[2])/0.45
	for a in arcs:
		a.rotation.y = sin(t*40.0 + a.position.z)*0.3
		a.scale.y = 0.6 + 0.4*absf(sin(t*23.0 + a.position.x))
	for m in coils:
		m.emission_energy_multiplier = 1.6 + 1.4*absf(sin(t*7.0 + m.get_instance_id()%7))
	for i in range(turbines.size()):
		turbines[i].rotation.x = t*2.0 + i
	for m in beacons:
		m.emission_energy_multiplier = 4.0 if fmod(t, 1.6) < 0.25 else 0.3
	for r in rings:
		(r[0] as Node3D).get_child(0).rotation.z = t*1.5
	spring_squash = maxf(0.0, spring_squash-delta*3.0)
	spring_pad.scale = Vector3(1.0+0.1*spring_squash, 1.0-0.45*spring_squash, 1.0+0.1*spring_squash)
	if is_instance_valid(hud.pad) and hud.pad.visible: hud.pad.hide()
	for q in pulled:
		var m: Node3D = q[0]
		var k: float = clampf((q[2] + delta*0.5)/0.32, 0.0, 1.0)
		m.position = (q[1] as Vector3).lerp(hero.position + Vector3.UP*0.9, k*k)
	var keep := []
	for e in effects:
		e[1] += delta
		var node: Node3D = e[0]
		var age: float = e[1]
		if age >= e[2]:
			node.queue_free()
			continue
		keep.append(e)
		if e[3] == "magnet" and age > 0.0:
			var k: float = age/e[2]
			node.position = hero.position + Vector3(0, 1.0, -1.0 - k*7.0)
			node.scale = Vector3.ONE*(1.0 + k*5.0)
			(node as MeshInstance3D).material_override.albedo_color.a = 1.0 - k
		elif e[3] == "swirl":
			node.position = hero.position + Vector3(0, 0.1, 0)
		elif (e[3] == "ring" or e[3] == "blast") and age > 0.0:
			var k: float = age/e[2]
			var reach: float = node.get_meta("reach")
			node.scale = Vector3.ONE*(0.4 + k*reach)
			if e[3] == "blast":
				node.position = (node.get_meta("origin") as Vector3) + Vector3(0, 0, -k*reach*1.6)
			(node as MeshInstance3D).material_override.albedo_color.a = 1.0 - k
		elif e[3] == "pad":
			node.scale.y = 1.0 - 0.6*maxf(0.0, 1.0 - age*5.0)
	effects = keep
	var flying := []
	for d in debris:
		var n: Node3D = d[0]
		d[3] -= delta
		if d[3] <= 0.0 or not is_instance_valid(n):
			if is_instance_valid(n): n.queue_free()
			continue
		d[1].y -= 20.0*delta
		n.position += d[1]*delta
		n.rotation += d[2]*delta
		flying.append(d)
	debris = flying
	for i in range(drones.size()):
		var dr := drones[i]
		if dr.has_meta("blasted") and clock - float(dr.get_meta("blasted")) < 2.5:
			dr.position.y = lerpf(dr.position.y, 9.0, 1.0-exp(-4.0*delta))
			dr.rotation.z += delta*8.0
	tint.visible = slow_time > 0.0
	var ready := special_cool <= 0.0
	var move: String = SPECIALS[selected] if selected in BUILT else "SMASH"
	special_label.text = ("%s  %s" % [move, "READY" if ready else "..."]) + "\nSPACE  /  SWIPE DOWN"
	special_label.modulate = Color(1,1,1,1) if ready else Color(1,1,1,0.45)
	special_label.visible = level_started and not level_finished

# ---------------------------------------------------------------- input

func _unhandled_key_input(event):
	if event is InputEventKey and event.pressed and not event.echo and level_started and not level_finished:
		match event.keycode:
			KEY_LEFT, KEY_A:
				change_lane(-1)
				return
			KEY_RIGHT, KEY_D:
				change_lane(1)
				return
			KEY_UP, KEY_W:
				jump_held = true
				request_jump()
				return
			KEY_DOWN, KEY_S:
				act()
				return
	if event is InputEventKey and not event.pressed and event.keycode in [KEY_UP, KEY_W]:
		jump_held = false
	super._unhandled_key_input(event)

func _input(event):
	# One thumb: swipe left or right to change lane, tap or swipe up to jump,
	# swipe down to act. A tap before the run starts begins it.
	if event is InputEventScreenTouch:
		if event.pressed:
			touches[event.index] = [event.position, Time.get_ticks_msec(), false]
			if not level_started and not level_finished:
				begin_level()
				touches[event.index][2] = true
		elif touches.has(event.index):
			var t: Array = touches[event.index]
			touches.erase(event.index)
			if not t[2]:
				var d: Vector2 = event.position - t[0]
				if d.length() < 30.0: request_jump()
				else: swipe(d)
			jump_held = false
	elif event is InputEventScreenDrag and touches.has(event.index):
		var t: Array = touches[event.index]
		var d: Vector2 = event.position - t[0]
		if not t[2] and d.length() > 44.0:
			t[2] = true
			swipe(d)
			if d.y < 0 and absf(d.y) > absf(d.x): jump_held = true

func swipe(d: Vector2):
	if absf(d.x) > absf(d.y): change_lane(1 if d.x > 0 else -1)
	elif d.y < 0: request_jump()
	else: act()

func sound_patrols() -> Array:
	var out := []
	for d in drones: out.append([d, "loop_drone", "bot_beep"])
	return out

func shot_spots() -> Array:
	return [
		["start", Vector3(0,0,13.0), 0.0, false],
		["crates", Vector3(center_x(-6.0),0,-6.0), 0.0, false],
		["glitch-ring", Vector3(center_x(-44.0),0,-44.0), 0.0, false, 0, 5],
		["zap", Vector3(center_x(-62.0),0,-62.0), 0.0, false, 0, 2],
		["sparks", Vector3(center_x(-88.0),0,-88.0), 0.0, false, 1, 2],
		["core", Vector3(center_x(-132.0),0,-132.0), 0.0, false, 1, 0],
		["drones", Vector3(center_x(-170.0),0,-170.0), 0.3, false, 2, 0],
		["flight", Vector3(lane_x(-222.0,-1),5.6,-222.0), 0.0, true, 2, 6],
		["flight-2", Vector3(lane_x(-232.0,-1),8.0,-232.0), 0.0, true, 2, 6],
		["roof", Vector3(lane_x(-244.0,-1)-0.4,ROOF_Y,-244.0), 0.0, true, 2, 6],
		["socket", Vector3(center_x(-150.0),0,-150.0), 0.0, false, 2, 0],
		["catwalk", Vector3(center_x(-238.0),HIGH,-238.0), 0.0, false, 3, 0],
		["finish", Vector3(center_x(-306.0),0,-306.0), 0.0, false, 3, 0],
	]

func shot_state(n: int):
	step = n
	zapped = n >= 1
	bridge_body.collision_layer = 1 if zapped else 0
	(bridge.get_node("Deck") as Node3D).rotation.x = 0.0 if zapped else -PI*0.45
	if n >= 2:
		kicked = 1.0
		shutter_open = 1.0
		shutter.position.y = 4.6
		core.position = Vector3(center_x(SHUTTER_Z), 6.0, SHUTTER_Z)
	lane = 0

