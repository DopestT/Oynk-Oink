extends "res://three/course.gd"
# Shared base for the rebuilt levels: a path into the screen made of chunky
# slabs and ramps (listed as segments), crooked rounded buildings either side,
# lamps and bunting, life that reacts to the pig, the tiny-wings power-up
# ("when pigs fly") and a low chase camera. A level lists its segments and
# builds its own machines on top. Morning Rush (rush_run.gd) came first and
# keeps its own copy of this code so its layout stays exactly as shown.
const Chunky = preload("res://three/chunky.gd")
const Wings = preload("res://three/wings.gd")
const RotorSpin = preload("res://three/rotor_spin.gd")

var world := Node3D.new()
var paint := Chunky.painted()
var gloss := Chunky.painted(0.35)
var paint_far := Chunky.painted()
var glow_mats := {}
var crates: Array = []
var flowers: Array[Node3D] = []
var perched: Array[Node3D] = []
var flock: Array[Node3D] = []
var crowd: Array[Node3D] = []
var live_parts: Array = []
var wings: Node3D
var wings_pickup := Node3D.new()
var fly_left := 0.0
var lamp_gate: Array[StandardMaterial3D] = []
var bulbs: Array[StandardMaterial3D] = []
var cam_height := 2.4
var look
var clock := 0.0
var surface_kind := "wood"
var power_sound := ""
var rotor: SkeletonModifier3D

# Path segments: [z_start, z_end, y_start, y_end, width, x]. Gaps are where none cover.
var segs: Array = []
var gate := Vector3.ZERO
var keep_clear: Array = []

# Colours a level sets before building.
var path_top := Color("f0b56a")
var path_board := Color("d48f4a")
var path_side := Color("b5503a")
var path_trim := Color("ffd166")
var leg_color := Color("6a3f6e")
var walls: Array = [Color("ff9466"),Color("ffc56b"),Color("5fcfa8"),Color("ff7f86"),Color("9d7fe0")]
var roofs: Array = [Color("ff6f91"),Color("6a3f6e"),Color("2bb3a3"),Color("ff9f43")]
var lit_windows := 0.25
var lamp_color := Color("ffe6a8")
var street_color := Color("4a4a6a")

# ---------------------------------------------------------------- setup

func begin_world(theme: String, day: bool):
	look = preload("res://three/level_look.gd").new().setup(theme)
	add_child(look)
	city.configure(self, day)
	for c in city.get_children():
		if c != city.marker: c.queue_free()
	add_child(world)

func finish_world():
	city.finish_gate(gate)
	for n in city.get_children():
		if n == city.marker or n == city.fuse: continue
		if n is MeshInstance3D and city.pickups.has(n): continue
		if n is GeometryInstance3D: n.visible = false
	wings = Wings.new()
	add_child(wings)
	wings.hide()
	for live in crates + [wings_pickup] + perched + flock + crowd + live_parts:
		(live as Node).set_meta("live", true)
	for f in flowers: f.get_parent().set_meta("live", true)
	var batches := {}
	collect(world, batches)
	for key in batches:
		var st: SurfaceTool = batches[key][0]
		var chunk := MeshInstance3D.new()
		chunk.mesh = st.commit()
		chunk.material_override = batches[key][1]
		if chunk.material_override == paint_far or glow_mats.values().has(chunk.material_override):
			chunk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(chunk)

func live(n: Node) -> Node:
	live_parts.append(n)
	return n

# Static rounded pieces become a few big meshes per material and stretch of path.
func collect(n: Node, batches: Dictionary):
	if n.has_meta("live"): return
	for c in n.get_children():
		collect(c, batches)
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		var mat := mi.material_override
		var bakeable := mat == paint or mat == gloss or mat == paint_far or glow_mats.values().has(mat)
		if bakeable and mi.mesh != null and mi.is_visible_in_tree():
			var key := "%d:%d" % [mat.get_instance_id(), floori(mi.global_position.z/24.0)]
			if not batches.has(key):
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				batches[key] = [st, mat]
			(batches[key][0] as SurfaceTool).append_from(mi.mesh, 0, mi.global_transform)
			mi.mesh = null

# ---------------------------------------------------------------- path

func seg(z0: float, z1: float, y0: float, y1: float, w: float, x := 0.0, thick := 0.7, color := Color.TRANSPARENT) -> StaticBody3D:
	segs.append([z0, z1, y0, y1, w, x])
	var l := z0 - z1
	var c := path_top if color.a == 0 else color
	if y0 == y1:
		return slab(Vector3(x, y0, (z0+z1)*0.5), w, l, thick, 0.0, c)
	return slab(Vector3(x, y0, z0), w, l, thick, y1-y0, c)

func seg_at(z: float) -> Array:
	var best: Array = []
	var best_d := INF
	for s in segs:
		if z <= s[0] and z >= s[1]: return s
		var d := minf(absf(z-s[0]), absf(z-s[1]))
		if d < best_d:
			best_d = d
			best = s
	return best

func path_height(z: float) -> float:
	var s := seg_at(z)
	if s.is_empty(): return 0.0
	var t := clampf((s[0]-z)/maxf(0.001, s[0]-s[1]), 0.0, 1.0)
	return lerpf(s[2], s[3], t)

func path_half(z: float) -> float:
	var s := seg_at(z)
	return 2.3 if s.is_empty() else s[4]*0.5

func path_x(z: float) -> float:
	var s := seg_at(z)
	return 0.0 if s.is_empty() else s[5]

func on_path(z: float) -> bool:
	for s in segs:
		if z <= s[0] and z >= s[1]: return true
	return false

func slab(top: Vector3, w: float, l: float, thick := 0.7, rise := 0.0, color := Color.TRANSPARENT) -> StaticBody3D:
	var c := path_top if color.a == 0 else color
	var body := StaticBody3D.new()
	world.add_child(body)
	var angle := atan2(rise, l)
	var length := sqrt(l*l + rise*rise)
	var center_z := top.z - l*0.5 if rise != 0.0 else top.z
	body.position = Vector3(top.x, top.y + rise*0.5, center_z) - Vector3(0, thick*0.5*cos(angle), -thick*0.5*sin(angle))
	body.rotation.x = angle
	var hit := CollisionShape3D.new()
	hit.shape = BoxShape3D.new()
	hit.shape.size = Vector3(w, thick, length)
	body.add_child(hit)
	var top_mesh := Chunky.rounded(Vector3(w, thick, length), 0.18, c, path_side, Vector2.ZERO, 0.0, 0.012, int(top.z*10), 9, [Vector3.DOWN])
	Chunky.place(body, top_mesh, Vector3.ZERO, paint)
	var boards := []
	var count := int(length/0.9)
	for i in range(count):
		var z := -length*0.5 + (i+0.5)*length/count
		boards.append(Transform3D(Basis().scaled(Vector3(w-0.5, 0.05, 0.08)), Vector3(0, thick*0.5+0.005, z)))
	if boards.size() > 0:
		scatter(body, box(), soft(path_board.darkened(0.18)), boards)
	for side: int in [-1,1]:
		var trim := Chunky.rounded(Vector3(0.22, 0.18, length-0.1), 0.07, path_trim, path_trim.darkened(0.12))
		Chunky.place(body, trim, Vector3(side*(w*0.5-0.14), thick*0.5+0.06, 0), paint)
	if rise == 0.0 and thick < 2.0:
		for side: int in [-1,1]:
			for z: float in [-length*0.35, length*0.35]:
				var leg := Chunky.rounded(Vector3(0.55, 8.0, 0.55), 0.14, leg_color, leg_color, Vector2.ZERO, 0.0, 0.0, 1, 0, [Vector3.DOWN])
				Chunky.place(body, leg, Vector3(side*(w*0.5-0.55), -4.2, z), paint)
	return body

func crate(at: Vector3, stamp := Color("ff9fb5")):
	var body := StaticBody3D.new()
	world.add_child(body)
	body.position = at + Vector3.UP*0.45
	var hit := CollisionShape3D.new()
	hit.shape = BoxShape3D.new()
	hit.shape.size = Vector3(0.9,0.9,0.9)
	body.add_child(hit)
	var wood := Chunky.rounded(Vector3(0.9,0.9,0.9), 0.1, Color("c98a4b"), Color("b0743c"), Vector2.ZERO, 0.0, 0.015, int(at.x*31+at.z))
	var shell := Chunky.place(body, wood, Vector3.ZERO, paint)
	for y: float in [-0.3, 0.3]:
		for side: int in [-1,1]:
			Chunky.place(shell, Chunky.rounded(Vector3(0.96,0.1,0.06),0.03,Color("7d4a2a"),Color("7d4a2a")), Vector3(0,y,side*0.46), paint)
			Chunky.place(shell, Chunky.rounded(Vector3(0.06,0.1,0.96),0.03,Color("7d4a2a"),Color("7d4a2a")), Vector3(side*0.46,y,0), paint)
	var snout := Chunky.place(shell, Chunky.barrel(0.17,0.04,stamp,stamp,16), Vector3(0,0,0.47), paint)
	snout.rotation.x = PI/2
	for s: int in [-1,1]:
		Chunky.place(shell, Chunky.barrel(0.04,0.05,stamp.darkened(0.55),stamp.darkened(0.55),8), Vector3(s*0.06,0,0.49), paint).rotation.x = PI/2
	crates.append(body)

# ---------------------------------------------------------------- city

func window(parent: Node3D, at: Vector3, size: Vector2, lit := false):
	var frame := Chunky.rounded(Vector3(size.x+0.18, size.y+0.18, 0.14), 0.06, Color("fff3e0"), Color("fff3e0"), Vector2.ZERO, 0.0, 0.0, 1, -1, [Vector3.FORWARD])
	Chunky.place(parent, frame, at, paint_far)
	var glass_color := lamp_color if lit else Color("8fc9ff")
	var glass := Chunky.rounded(Vector3(size.x, size.y, 0.16), 0.05, glass_color, glass_color, Vector2.ZERO, 0.0, 0.0, 1, -1, [Vector3.FORWARD])
	Chunky.place(parent, glass, at+Vector3(0,0,0.02), glow(glass_color, 0.9) if lit else gloss)
	Chunky.place(parent, Chunky.rounded(Vector3(size.x+0.3,0.12,0.3),0.04,Color("fff3e0"),Color("e8d6bc"), Vector2.ZERO, 0.0, 0.0, 1, -1, [Vector3.FORWARD]), at+Vector3(0,-size.y*0.5-0.1,0.08), paint_far)

# A shared glowing material per colour, baked like the painted pieces.
func glow(color: Color, energy := 1.5) -> StandardMaterial3D:
	var key := "%s|%s" % [color.to_html(), energy]
	if not glow_mats.has(key):
		var m := Chunky.painted(0.5)
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = energy
		glow_mats[key] = m
	return glow_mats[key]

# Near row: roofs just below or above the path. Mid row: taller, leaning, no shadows.
func build_city(seed: int, z_from: float, z_to: float, skip := Callable()):
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var z := z_from
	while z > z_to:
		var depth := rng.randf_range(4.5, 7.5)
		for side: int in [-1,1]:
			var width := rng.randf_range(3.8,5.2)
			var gap := path_half(z) + rng.randf_range(1.1, 2.2)
			var near_x := path_x(z) + side*(gap + width*0.5)
			var h := rng.randf_range(5.0, 11.0)
			var top_y := path_height(z) - rng.randf_range(1.2, 3.4) if rng.randf() < 0.75 else path_height(z) + rng.randf_range(1.0, 3.0)
			var skipped: bool = skip.is_valid() and skip.call(z, side)
			if not skipped:
				house(Vector3(near_x, top_y - h*0.5, z - depth*0.5), Vector3(width, h, depth),
					walls[rng.randi()%walls.size()], roofs[rng.randi()%roofs.size()], rng, side)
			var mh := rng.randf_range(12.0, 22.0)
			house(Vector3(side*rng.randf_range(15.5,19.0)+path_x(z), path_height(z) - 8.0 + mh*0.5, z - depth*0.5), Vector3(rng.randf_range(4.5,6.5), mh, depth*0.9),
				walls[rng.randi()%walls.size()].darkened(0.08), roofs[rng.randi()%roofs.size()], rng, side, true)
		z -= depth + rng.randf_range(0.3, 1.2)
	var length := z_from - z_to + 20.0
	var street := Chunky.rounded(Vector3(9.0,0.4,length), 0.1, street_color, street_color.darkened(0.2), Vector2.ZERO, 0.0, 0.0, 1, 0, [Vector3.DOWN])
	Chunky.place(world, street, Vector3(0.0,-8.2,(z_from+z_to)*0.5), paint)
	var count := int(length/4.6)
	for i in range(count):
		Chunky.place(world, Chunky.rounded(Vector3(0.18,0.05,1.6),0.02,Color("ffd166"),Color("ffd166")), Vector3(0.0,-7.97,z_from+8.0-i*4.6), paint)

func house(center: Vector3, size: Vector3, wall: Color, roof: Color, rng: RandomNumberGenerator, side: int, far := false):
	var lean := Vector2(rng.randf_range(-0.35,0.35), rng.randf_range(-0.2,0.2))
	var hidden := [Vector3.DOWN, Vector3(side,0,0)]
	var mesh := Chunky.rounded(size, 0.35, wall.lightened(0.1), wall, lean, rng.randf_range(0.0,0.08), 0.0 if far else 0.04, rng.randi(), 0, hidden)
	var node := Chunky.place(world, mesh, center, paint_far if far else paint)
	var mat: StandardMaterial3D = paint_far if far else paint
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
	var cap := Chunky.rounded(Vector3(size.x+0.6, 0.7, size.z+0.6), 0.3, roof, roof.darkened(0.15), Vector2.ZERO, 0.08, 0.0, rng.randi(), 0 if far else 1, [Vector3.DOWN])
	Chunky.place(node, cap, Vector3(lean.x, size.y*0.5+0.2, lean.y), mat)
	if rng.randf() < 0.6:
		var ch := Chunky.rounded(Vector3(0.6,1.4,0.6),0.12,Color("c96a4a"),Color("a85a3e"),Vector2(rng.randf_range(-0.1,0.1),0))
		Chunky.place(node, ch, Vector3(lean.x+rng.randf_range(-1,1), size.y*0.5+1.0, lean.y+rng.randf_range(-1,1)), mat)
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
				window(w, Vector3.ZERO, Vector2(0.9,1.1), rng.randf() < lit_windows)
	if rng.randf() < 0.5:
		var f := Node3D.new()
		node.add_child(f)
		f.position = Vector3(lean.x*0.7, size.y*0.2, size.z*0.5+0.02+lean.y*0.7)
		window(f, Vector3.ZERO, Vector2(1.2,1.2), rng.randf() < lit_windows*1.2)

# ---------------------------------------------------------------- dressing

func lamp_posts(z_from: float, z_to: float, every := 7.0):
	var z := z_from
	var side := 1
	while z > z_to:
		var y := path_height(z)
		var flat := on_path(z+0.7) and on_path(z-0.7) and absf(path_height(z+0.6) - path_height(z-0.6)) < 0.01
		var clear := true
		for k: float in keep_clear:
			if absf(z-k) < 2.8: clear = false
		if flat and clear:
			var x := path_x(z) + side*(path_half(z) + 0.05)
			Chunky.place(world, Chunky.barrel(0.09,2.6,leg_color,leg_color,10), Vector3(x,y+1.3,z), paint)
			Chunky.place(world, Chunky.rounded(Vector3(0.3,0.16,0.3),0.07,leg_color,leg_color), Vector3(x,y+2.62,z), paint)
			orb(world, Vector3(x,y+2.86,z), 0.17, lamp_color, 1.6)
		z -= every
		side = -side

func bunting(zs: Array, colors: Array, lift := 5.3):
	for z: float in zs:
		var y := path_height(z) + lift
		var half := path_half(z) + 2.5
		var cx := path_x(z)
		var prev := Vector3.ZERO
		for i in range(13):
			var t := float(i)/12.0
			var at := Vector3(cx + lerpf(-half, half, t), y - 0.7*(1.0-pow(2.0*t-1.0,2.0)), z)
			if i > 0:
				var d := at - prev
				var cord := Chunky.rounded(Vector3(d.length(),0.03,0.03),0.01,Color("3a3550"),Color("3a3550"))
				var c := Chunky.place(world, cord, (at+prev)*0.5, paint)
				c.rotation.z = atan2(d.y, d.x)
				var flag := Chunky.rounded(Vector3(0.34,0.42,0.03),0.04,colors[i%colors.size()],colors[i%colors.size()])
				var f := Chunky.place(world, flag, (at+prev)*0.5 - Vector3.UP*0.24, paint)
				f.rotation.z = PI*0.25
			prev = at

func pots(spots: Array, petals: Array):
	for i in range(spots.size()):
		var pot := Node3D.new()
		world.add_child(pot)
		pot.position = spots[i]
		Chunky.place(pot, Chunky.barrel(0.32,0.5,Color("d9714c"),Color("c25e3c")), Vector3(0,0.25,0), paint)
		var bush := Chunky.rounded(Vector3(0.62,0.55,0.62), 0.26, Color("5cc97a"), Color("3fae6a"))
		var leaf := Chunky.place(pot, bush, Vector3(0,0.72,0), paint)
		for k in range(4):
			var a := TAU*k/4.0 + i
			Chunky.place(leaf, Chunky.rounded(Vector3.ONE*0.13, 0.0, petals[(i+k)%petals.size()], petals[(i+k)%petals.size()]), Vector3(cos(a)*0.24,0.2,sin(a)*0.24), paint).rotation.y = a
		flowers.append(leaf)

func birds(spots: Array):
	for at: Vector3 in spots:
		var bird := bird_mesh()
		world.add_child(bird)
		bird.position = at
		bird.set_meta("home", at)
		bird.set_meta("flying", 0.0)
		flock.append(bird)

func bird_mesh() -> Node3D:
	var b := Node3D.new()
	Chunky.place(b, Chunky.rounded(Vector3(0.24,0.2,0.34),0.09,Color("f2f2f2"),Color("b8bccc")), Vector3(0,0.1,0), paint)
	Chunky.place(b, Chunky.rounded(Vector3(0.16,0.15,0.16),0.07,Color("f2f2f2"),Color("d0d4e0")), Vector3(0,0.24,0.16), paint)
	Chunky.place(b, Chunky.rounded(Vector3(0.05,0.04,0.1),0.015,Color("ffb347"),Color("ffb347")), Vector3(0,0.23,0.27), paint)
	for s: int in [-1,1]:
		var wing := Chunky.place(b, Chunky.rounded(Vector3(0.28,0.04,0.2),0.02,Color("d8dce8"),Color("b8bccc")), Vector3(s*0.16,0.14,0), paint)
		wing.name = "W%d" % (s+1)
	return b

# Crew pigs cheering at the finish, drawn only when the pig is near.
func cheer(at: Vector3, names: Array):
	for i in range(names.size()):
		var fan: Node3D = load("res://art/%s.glb" % names[i]).instantiate()
		world.add_child(fan)
		fan.position = at + Vector3(i*0.9, 0.0, i*0.4)
		fan.rotation.y = 0.4 - i*0.15
		var player := fan.find_child("AnimationPlayer",true,false) as AnimationPlayer
		if player and player.has_animation("Idle"):
			player.get_animation("Idle").loop_mode = Animation.LOOP_LINEAR
			player.play("Idle")
			player.seek(i*0.37, true)
		fan.set_meta("phase", i*1.3)
		for m in fan.find_children("*", "GeometryInstance3D", true, false):
			(m as GeometryInstance3D).visibility_range_end = 32.0
			(m as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		crowd.append(fan)

func steam(spots: Array, tint := Color(1,1,1,0.35)):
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
		fade.set_color(0, tint)
		fade.set_color(1, Color(tint.r,tint.g,tint.b,0))
		puff.color_ramp = fade
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE*0.9
		var mat := StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.vertex_color_use_as_albedo = true
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		mat.albedo_texture = look.puff_texture()
		quad.material = mat
		puff.mesh = quad

# A billboard on posts with a line of blinking bulbs. Returns the board's centre.
func billboard(at: Vector3, headline: String, small: String, face: Color, ink: Color, frame_color: Color):
	var board := Chunky.rounded(Vector3(6.2,2.4,0.4), 0.3, face, face.darkened(0.08), Vector2.ZERO, 0.0, 0.02, 4)
	Chunky.place(world, board, at, paint)
	Chunky.place(world, Chunky.rounded(Vector3(6.6,2.8,0.3),0.34,frame_color,frame_color.darkened(0.12)), at+Vector3(0,0,-0.22), paint)
	city.signboard(world, at+Vector3(0,0.35,0.25), headline, 64, ink)
	city.signboard(world, at+Vector3(0,-0.6,0.25), small, 34, ink.darkened(0.3))
	for i in range(9):
		bulbs.append(orb(world, at+Vector3(-2.9+i*0.72,1.3,0.25), 0.08, Color("ffd166"), 2.5).material_override)

# The wings, hovering, with a little sign.
func place_wings(at: Vector3, label := "WINGS?"):
	world.add_child(wings_pickup)
	wings_pickup.position = at + Vector3.UP*1.1
	wings_pickup.set_meta("base_y", wings_pickup.position.y)
	var preview := Wings.new()
	wings_pickup.add_child(preview)
	preview.scale = Vector3.ONE*1.6
	city.rim(wings_pickup, Vector3(0,-1.0,0), 0.7, Color("ff9fff"))
	city.signboard(world, at+Vector3(0,2.3,0), label, 30, Color("ff9fff"))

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

var orb_mesh: SphereMesh
func orb(parent: Node3D, at: Vector3, r: float, color: Color, energy: float) -> MeshInstance3D:
	if orb_mesh == null:
		orb_mesh = SphereMesh.new()
		orb_mesh.radius = 1.0
		orb_mesh.height = 2.0
		orb_mesh.radial_segments = 10
		orb_mesh.rings = 5
	var m := MeshInstance3D.new()
	m.mesh = orb_mesh
	m.material_override = soft(color, energy)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	m.position = at
	m.scale = Vector3.ONE*r
	return m

func smash_crates():
	for c in crates:
		var body: StaticBody3D = c
		if body.visible and body.position.distance_to(hero.position+Vector3.UP*0.45) < 1.6:
			body.visible = false
			body.collision_layer = 0
			energy_tokens += 5
			fx.fire(body.position,16,1.9,true)
			cues.cue("pickup")

# ---------------------------------------------------------------- play

# The base movement keeps a pig inside an 18 m square. These courses are
# longer, so each step is taken from a local origin and moved back afterwards.
func travel(dt: float):
	var origin := Vector3(hero.position.x, 0, hero.position.z)
	hero.position -= origin
	super.travel(dt)
	hero.position += origin

func request_jump():
	if fly_left > 0 and level_started and not level_finished and respawn_delay <= 0 and not on_ground:
		walker.velocity.y = maxf(walker.velocity.y, 4.6)
		jumping = true
		cues.cue("jump")
		wings.flap()
		return
	super.request_jump()

func after_action():
	smash_crates()

func select_hero(i: int):
	super.select_hero(i)
	rotor = RotorSpin.attach(hero, i)

func play_action():
	# Nibbles' tunnel dive has no tunnel here, so his propeller hat lifts him instead.
	if selected == 6 and level_started and not level_finished and respawn_delay <= 0 and not has_method("special"):
		propeller_hop()
		after_action()
		return
	super.play_action()

func propeller_hop():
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

func recover_course():
	fly_left = 0.0
	wings.hide()

func tick_course(dt: float):
	clock += dt
	if fly_left > 0:
		walker.velocity.y += 10.5*dt
		walker.velocity.y = maxf(walker.velocity.y, -2.4)
		fly_left = maxf(0.0, fly_left-dt)
		if fly_left == 0:
			wings.hide()
			tell("The wings gave up. Pigs, it turns out, are heavy.")

# A pad that throws the pig up when it lands on it. Returns true on a bounce.
func bounce_on(pad: Vector3, half: Vector2, speed: float) -> bool:
	var pos := hero.position
	if on_ground and absf(pos.x-pad.x) < half.x and absf(pos.z-pad.z) < half.y and pos.y > pad.y+0.2 and pos.y < pad.y+0.7:
		walker.velocity.y = speed
		jumping = true
		on_ground = false
		cues.cue("jump")
		fx.fire(pos,10,1.6)
		return true
	return false

func after_move():
	var pos := hero.position
	if wings_pickup.visible and wings_pickup.get_parent() and pos.distance_to(wings_pickup.position-Vector3.UP*0.6) < 1.2:
		wings_pickup.visible = false
		fly_left = 8.0
		wings.show()
		cues.cue("bonus")
		fx.fire(pos+Vector3.UP,20,2.2,true)
		tell("WHEN PIGS FLY   /   Tap Jump to flap")

func hint() -> String:
	if fly_left > 0: return "Flap with Jump (J). The billboard roof has the fuse.   %d s" % ceili(fly_left)
	return ""

func frame(dt: float, snap: bool):
	# A low camera close behind the pig, looking ahead along the path.
	var pos := hero.position
	var flying := fly_left > 0
	var height := (3.6 if flying else 2.4)
	var back := (6.6 if flying else 4.9)
	var lead := Vector3(move_velocity.x*0.12, 0, minf(0.0, move_velocity.z)*0.25)
	camera_lead = lead if snap else camera_lead.lerp(lead, 1.0-exp(-3.0*dt))
	var floor_y := maxf(pos.y, path_height(pos.z)) if not flying else pos.y
	var dest := Vector3(lerpf(path_x(pos.z), pos.x, 0.7) + 0.18, floor_y*0.85 + pos.y*0.15, pos.z) + camera_lead
	camera_goal = dest if snap else camera_goal.lerp(dest, 1.0-exp(-7.0*dt))
	cam_height = height if snap else lerpf(cam_height, height, 1.0-exp(-2.5*dt))
	camera.position = camera_goal + Vector3(0, cam_height, back)
	camera.look_at(camera_goal + Vector3(0, 0.9, -4.2))
	if not snap: camera.fov = lerpf(camera.fov, 64.0, 1.0-exp(-3.0*dt))

# Time between physics steps, for smooth movement on fast screens.
func smooth_clock() -> float:
	return clock + Engine.get_physics_interpolation_fraction()/float(Engine.physics_ticks_per_second)

func _process(delta):
	super._process(delta)
	if not is_inside_tree() or not is_instance_valid(hero): return
	var t := smooth_clock()
	wings_pickup.rotation.y = t*2.0
	if wings_pickup.has_meta("base_y"):
		wings_pickup.position.y = float(wings_pickup.get_meta("base_y")) + 0.15*sin(t*3.0)
	for m in lamp_gate:
		m.albedo_color = City.MINT if step == 3 else City.RED
		m.emission = m.albedo_color
	for f in flowers:
		var d: float = f.global_position.distance_to(hero.position)
		var push := clampf(1.6-d, 0.0, 1.0)
		f.rotation.z = 0.08*sin(t*2.0+f.position.x) + 0.35*push*sin(t*14.0)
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
	if wings.visible:
		wings.global_transform = hero.get_global_transform_interpolated()
		wings.tick(delta, on_ground)

# Gate pillars with lamps that turn from red to mint on the last step.
func finish_arch(at: Vector3, pillar: Color, beam: Color):
	for s: int in [-1,1]:
		Chunky.place(world, Chunky.rounded(Vector3(0.7,3.6,0.7), 0.2, pillar, pillar.darkened(0.12)), at+Vector3(s*1.8,1.8,0), paint)
		lamp_gate.append(orb(world, at+Vector3(s*1.8,3.85,0), 0.22, City.RED, 1.5).material_override)
	Chunky.place(world, Chunky.rounded(Vector3(4.6,0.7,0.8),0.3,beam,beam.darkened(0.12)), at+Vector3(0,3.6,0), paint)
