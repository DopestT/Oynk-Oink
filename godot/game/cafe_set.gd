extends Node3D

const WALNUT: = Color("#62332b")
const DARK: = Color("#3e2227")
const BRONZE: = Color("#a97038")
const GOLD: = Color("#efb969")
const IVORY: = Color("#ffe0aa")
const TEAL: = Color("#369494")
const BERRY: = Color("#5a304d")
const CORAL: = Color("#d57f77")
const ROOM_TILE: = Color("#d89c8a")
var mats: = {}
var geometry: = {}
var vapor: Array[MeshInstance3D] = []
var vapor_base: Array[Vector3] = []
var clock: = 0.0
const NPC = preload("res://game/cafe_npc.gd")
var cast: Array[Node3D] = []
var observed_strikes: = 0
var observed_reveals: = 0
var observed_clears: = 0
var tile_texture: ImageTexture
var wood_texture: ImageTexture

func _ready() -> void :
	tile_texture = grain(false)
	wood_texture = grain(true)
	dress_floor()
	dress_walls()
	for i in range(5):
		make_urn(i)
	front_fascia()
	populate()

func populate() -> void :
	var marks: = [Vector3(-4.77, 0, -2.64), Vector3(-1.61, 0.19, -2.25), Vector3(1.42, 0, -2.65), Vector3(4.57, 0.19, -2.23)]
	for i in range(marks.size()):
		var at: Vector3 = marks[i]
		var sit: = i == 1 or i == 3
		if sit:
			cylinder(Vector3(at.x, 0.095, at.z - 0.025), 0.284, 0.18, WALNUT, self, 0.15)
			cylinder(Vector3(at.x, 0.176, at.z - 0.025), 0.3, 0.06, IVORY, self, 0.1)
		var patron: Node3D = NPC.new()
		patron.name = ["Barista", "GlassesGuest", "RailGuest", "ScarfGuest"][i]
		add_child(patron)
		patron.position = at
		patron.build(self, i, i == 0, sit)
		cast.append(patron)

func watch_strike(at: Vector3) -> void :
	observed_strikes += 1
	for patron in cast:
		patron.react(NPC.Cue.WATCH, at)

func follow_chain(at: Vector3) -> void :
	for patron in cast:
		if patron.cue == NPC.Cue.WATCH:
			patron.face(at)

func cheer(at: Vector3, won: bool) -> void :
	if won:
		observed_clears += 1
	else:
		observed_reveals += 1
	for i in range(cast.size()):
		if won or i != 0:
			cast[i].react(NPC.Cue.CHEER, at)

func react_miss(at: Vector3) -> void :
	for patron in cast:
		patron.react(NPC.Cue.MISS, at)

func reset_cast() -> void :
	observed_strikes = 0
	observed_reveals = 0
	observed_clears = 0
	for patron in cast:
		patron.reset()

func grain(wood: bool) -> ImageTexture:
	var img: = Image.create_empty(64, 64, false, Image.FORMAT_RGB8)
	var noise: = FastNoiseLite.new()
	noise.seed = 763 if wood else 355
	noise.frequency = 0.12
	for y in range(64):
		for x in range(64):
			var f: = noise.get_noise_2d(float(x) * (0.12 if wood else 0.75), float(y) * (3.7 if wood else 0.75))
			var g: = (sin(float(y) * 1.52 + f * 2.4) * 0.034 if wood else 0.0)
			var shade: = clampf(0.93 + f * 0.085 + g, 0.78, 1.0)
			img.set_pixel(x, y, Color(shade, shade, shade))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func mat(tint: Color, metal: float, glow: float) -> StandardMaterial3D:
	var key: = "%s/%.2f/%.2f" % [tint.to_html(), metal, glow]
	if mats.has(key):
		return mats[key]
	var m: = StandardMaterial3D.new()
	m.albedo_color = tint
	m.roughness = 0.25 if metal > 0.3 else 0.63
	m.metallic = metal
	if tint == WALNUT or tint == DARK:
		m.albedo_texture = wood_texture
	if tint == ROOM_TILE or tint == ROOM_TILE.lightened(0.12) or tint == CORAL or tint == CORAL.darkened(0.07):
		m.albedo_texture = tile_texture
	if glow > 0:
		m.emission_enabled = true
		m.emission = tint
		m.emission_energy_multiplier = glow
	mats[key] = m
	return m

func place(mesh: Mesh, parent: Node3D, p: Vector3, scale_value: Vector3, color: Color, metal: = 0.0, glow: = 0.0) -> MeshInstance3D:
	var item: = MeshInstance3D.new()
	item.mesh = mesh
	item.material_override = mat(color, metal, glow)
	(self if parent == null else parent).add_child(item)
	item.position = p
	item.scale = scale_value
	return item

func box(p: Vector3, size: Vector3, c: Color, parent: Node3D = null, metal: = 0.0, glow: = 0.0) -> MeshInstance3D:
	if not geometry.has("box"):
		geometry["box"] = BoxMesh.new()
	return place(geometry["box"], parent, p, size, c, metal, glow)

func round_piece(p: Vector3, size: Vector3, c: Color, parent: Node3D = null, metal: = 0.0, glow: = 0.0) -> MeshInstance3D:
	if not geometry.has("ball"):
		var mesh: = SphereMesh.new()
		mesh.radial_segments = 20
		mesh.rings = 9
		geometry["ball"] = mesh
	return place(geometry["ball"], parent, p, size, c, metal, glow)

func cylinder(p: Vector3, r: float, h: float, c: Color, parent: Node3D = null, metal: = 0.0, glow: = 0.0, taper: = 1.0) -> MeshInstance3D:
	var key: = "cyl-%.2f" % taper
	if not geometry.has(key):
		var mesh: = CylinderMesh.new()
		mesh.top_radius = 0.5
		mesh.bottom_radius = 0.5 * taper
		mesh.height = 1
		mesh.radial_segments = 20
		mesh.rings = 1
		geometry[key] = mesh
	return place(geometry[key], parent, p, Vector3(r * 2, h, r * 2), c, metal, glow)

func ring(p: Vector3, r: float, c: Color, parent: Node3D = null, metal: = 0.0) -> MeshInstance3D:
	if not geometry.has("torus"):
		var mesh: = TorusMesh.new()
		mesh.inner_radius = 0.405
		mesh.outer_radius = 0.5
		mesh.rings = 20
		mesh.ring_segments = 7
		geometry["torus"] = mesh
	return place(geometry["torus"], parent, p, Vector3.ONE * (2 * r), c, metal)

func dress_floor() -> void :

	box(Vector3(0, - 0.11, 0), Vector3(17.55, 0.16, 10.35), DARK)
	box(Vector3(0, 0.001, 0), Vector3(15.78, 0.018, 8.84), WALNUT)
	var tile_groups: Array[MultiMeshInstance3D] = []
	for i in range(4):
		var inst: = MultiMeshInstance3D.new()
		var mm: = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var tile: = BoxMesh.new()
		tile.size = Vector3(0.971, 0.015, 0.97)
		tile.material = mat([ROOM_TILE, ROOM_TILE.lightened(0.12), CORAL, CORAL.darkened(0.07)][i], 0.0, 0.0)
		mm.mesh = tile
		mm.instance_count = 32
		inst.multimesh = mm
		add_child(inst)
		tile_groups.append(inst)
	var count: = PackedInt32Array([0, 0, 0, 0])
	for i in range(16):
		for k in range(8):
			var variant: = 2 * ((i + k) % 2) + ((i * 11 + k * 13) % 7) % 2
			if count[variant] >= 32:
				variant = 2 * ((i + k) % 2) + 1 - (variant % 2)
			var p: = Vector3(float(i) - 7.5, 0.017, float(k) - 3.5)
			tile_groups[variant].multimesh.set_instance_transform(count[variant], Transform3D(Basis.IDENTITY, p))
			count[variant] += 1
	box(Vector3(0, 0.027, 0), Vector3(15.42, 0.018, 1.49), BERRY)
	for z in [ - 0.77, 0.77]:
		box(Vector3(0, 0.04, z), Vector3(15.49, 0.035, 0.082), BRONZE, self, 0.43)
		box(Vector3(0, 0.059, z), Vector3(15.41, 0.022, 0.027), GOLD, self, 0.38)
		for i in range(13):
			cylinder(Vector3(-7.2 + float(i) * 1.2, 0.077, z), 0.052, 0.022, GOLD, self, 0.48)

func dress_walls() -> void :
	box(Vector3(0, 1.83, -4.73), Vector3(16.3, 3.74, 0.24), WALNUT)
	box(Vector3(0, 0.33, -3.83), Vector3(15.48, 0.59, 1.05), DARK)
	box(Vector3(0, 0.66, -3.83), Vector3(15.6, 0.11, 1.1), IVORY)
	box(Vector3(0, 0.72, -3.33), Vector3(15.63, 0.059, 0.058), BRONZE, self, 0.33)
	box(Vector3(0, 3.47, -4.48), Vector3(16.26, 0.33, 0.55), CORAL)
	box(Vector3(0, 3.28, -4.22), Vector3(16.29, 0.072, 0.11), GOLD, self, 0.46)
	for i in range(5):
		var x: = -6.0 + float(i) * 3.0
		city_window(x)
		box(Vector3(x - 1.49, 1.85, -4.51), Vector3(0.1, 3.42, 0.16), BRONZE, self, 0.21)
		var ribbon: = round_piece(Vector3(x, 3.42, -4.18), Vector3(2.95, 0.46, 0.33), CORAL.lightened(0.1))
		ribbon.rotation.z = 0.025 if i % 2 == 0 else - 0.025
		var lamp: = OmniLight3D.new()
		lamp.light_color = Color("#ffba77")
		lamp.light_energy = 0.17
		lamp.omni_range = 3.2
		add_child(lamp)
		lamp.position = Vector3(x, 2.15, -2.95)
		cylinder(Vector3(x + 1.34, 2.98, -4.45), 0.1, 0.1, BRONZE, self, 0.48)
		round_piece(Vector3(x + 1.34, 2.83, -4.41), Vector3(0.21, 0.26, 0.16), IVORY, self, 0.0, 0.4)
	for s in [-1, 1]:
		var x: = float(s) * 8.05
		box(Vector3(x, 0.35, 0), Vector3(0.32, 0.7, 9.24), WALNUT)
		box(Vector3(x, 0.72, 0), Vector3(0.34, 0.08, 9.29), BRONZE, self, 0.43)

func city_window(x: float) -> void :
	box(Vector3(x, 2.18, -4.59), Vector3(2.63, 1.88, 0.08), BRONZE, self, 0.22)
	box(Vector3(x, 2.19, -4.52), Vector3(2.47, 1.71, 0.075), Color("#93bedc"), self, 0.0, 0.32)
	box(Vector3(x, 1.62, -4.46), Vector3(2.43, 0.51, 0.05), Color("#f4b495"), self, 0.0, 0.32)
	for j in range(4):
		var xx: = x - 1.0 + float(j) * 0.63
		var h: = 0.38 + float((j * 7 + int(x + 7.0)) % 5) * 0.1
		box(Vector3(xx, 1.38 + h * 0.5, -4.416), Vector3(0.44, h, 0.055), Color("#ad697b").lightened(0.075 * float(j)))
		var roof: = cylinder(Vector3(xx, 1.45 + h, -4.414), 0.24, 0.16, Color("#de897b"), self, 0.08, 0.0, 1.42)
		roof.scale.z *= 0.26
	for u in [-1, 1]:
		box(Vector3(x + float(u) * 1.22, 2.19, -4.31), Vector3(0.076, 1.74, 0.2), WALNUT)
	box(Vector3(x, 2.19, -4.3), Vector3(0.075, 1.73, 0.2), WALNUT)
	box(Vector3(x, 2.31, -4.3), Vector3(2.5, 0.08, 0.2), WALNUT)
	box(Vector3(x, 1.34, -4.3), Vector3(2.68, 0.11, 0.28), IVORY)

func make_urn(i: int) -> void :
	var x: = -6.0 + float(i) * 3.0
	var urn: = Node3D.new()
	urn.name = "EspressoBoiler%02d" % (i + 1)
	add_child(urn)
	urn.position = Vector3(x, 0.76, -3.86)
	box(Vector3(0, 0.075, 0.09), Vector3(1.58, 0.13, 1.04), DARK, urn)
	box(Vector3(0, 0.155, 0.11), Vector3(1.5, 0.1, 0.99), BRONZE, urn, 0.52)
	box(Vector3(0, 0.208, 0.31), Vector3(0.93, 0.045, 0.56), Color("#76555a"), urn, 0.57)
	for j in range(5):
		box(Vector3( - 0.34 + float(j) * 0.17, 0.237, 0.32), Vector3(0.03, 0.018, 0.42), GOLD, urn, 0.53)
	cylinder(Vector3(0, 0.28, - 0.09), 0.56, 0.14, BRONZE, urn, 0.52)
	cylinder(Vector3(0, 0.67, - 0.09), 0.51, 0.72, WALNUT, urn, 0.2)
	for y in [0.36, 0.92, 1.02]:
		cylinder(Vector3(0, y, - 0.09), 0.55, 0.11, GOLD, urn, 0.5)
	round_piece(Vector3(0, 1.07, - 0.09), Vector3(1.03, 0.27, 1.02), IVORY, urn, 0.19)
	cylinder(Vector3(0, 1.25, - 0.09), 0.09, 0.2, BRONZE, urn, 0.53)
	round_piece(Vector3(0, 1.36, - 0.09), Vector3(0.23, 0.22, 0.23), GOLD, urn, 0.42)
	for s in [-1, 1]:
		var hoop: = ring(Vector3(0.53 * float(s), 0.7, - 0.09), 0.255, IVORY, urn, 0.1)
		hoop.rotation.x = PI / 2
		hoop.scale.y *= 0.73
		box(Vector3(0.47 * float(s), 0.74, 0.102), Vector3(0.19, 0.1, 0.14), BRONZE, urn, 0.54)
	var gauge: = cylinder(Vector3(0, 0.78, 0.43), 0.165, 0.08, GOLD, urn, 0.53)
	gauge.rotation.x = PI / 2
	var dial: = cylinder(Vector3(0, 0.78, 0.48), 0.122, 0.022, IVORY, urn)
	dial.rotation.x = PI / 2
	var hand: = box(Vector3(0.02, 0.793, 0.501), Vector3(0.026, 0.125, 0.015), DARK, urn)
	hand.rotation.z = - 0.48
	var tap: = cylinder(Vector3(0, 0.48, 0.49), 0.075, 0.29, BRONZE, urn, 0.6)
	tap.rotation.x = PI / 2
	cylinder(Vector3(0, 0.4, 0.61), 0.084, 0.13, GOLD, urn, 0.54)
	for j in range(3):
		var spot: = Vector3(x, 2.13, -3.89)
		var puff: = round_piece(spot, Vector3.ONE * 0.14, IVORY)
		var fog: = StandardMaterial3D.new()
		fog.albedo_color = Color(IVORY, 0.19)
		fog.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fog.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		puff.material_override = fog
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		vapor.append(puff)
		vapor_base.append(spot)
	if i < 4:
		for j in range(2):
			var cup: = cylinder(Vector3(x + 1.39, 0.85 + float(j) * 0.19, -3.54), 0.146, 0.17, IVORY, self, 0.03, 0.0, 0.76)
			var handle: = ring(Vector3(x + 1.55, 0.86 + float(j) * 0.19, -3.53), 0.068, IVORY)
			handle.rotation.x = PI / 2
			cup.rotation.y = float(j) * 0.17

func trim_cup(cup: MeshInstance3D) -> void :
	cup.mesh = null
	cylinder(Vector3(0, - 0.151, 0), 0.255, 0.04, IVORY, cup, 0.15)
	cylinder(Vector3(0, - 0.031, 0), 0.183, 0.227, TEAL, cup, 0.24, 0.0, 0.7)
	cylinder(Vector3(0, 0.087, 0), 0.186, 0.035, GOLD, cup, 0.35)
	cylinder(Vector3(0, 0.109, 0), 0.151, 0.012, Color("#995b3a"), cup)
	var handle: = ring(Vector3(0.191, - 0.019, 0.005), 0.101, TEAL, cup, 0.19)
	handle.rotation.x = PI / 2
	for i in range(3):
		var milk: = round_piece(Vector3(0, 0.119, - 0.058 + float(i) * 0.055), Vector3(0.1 + float(i) * 0.028, 0.012, 0.078), IVORY, cup)
		milk.rotation.y = float(i) * 0.12

func front_fascia() -> void :
	box(Vector3(0, 0.21, 4.61), Vector3(16.42, 0.55, 0.32), WALNUT)
	box(Vector3(0, 0.505, 4.59), Vector3(16.55, 0.085, 0.36), GOLD, self, 0.52)
	box(Vector3(0, 0.025, 4.81), Vector3(16.54, 0.085, 0.18), BRONZE, self, 0.37)
	for j in range(29):
		box(Vector3(-7.95 + float(j) * 0.564, 0.24, 4.796), Vector3(0.05, 0.34, 0.063), WALNUT.lightened(0.13))
	for s in [-1, 1]:
		var x: = 7.54 * float(s)
		cylinder(Vector3(x, 0.56, 4.25), 0.19, 0.22, BRONZE, self, 0.36)
		for i in range(5):
			var angle: = float(i) * TAU / 5
			var leaf: = round_piece(Vector3(x + cos(angle) * 0.19, 0.78 + float(i % 2) * 0.08, 4.25 + sin(angle) * 0.17), Vector3(0.4, 0.13, 0.19), Color("#5b8756").lightened(0.06 * float(i)))
			leaf.rotation.y = - angle

func _process(delta: float) -> void :
	clock += minf(delta, 0.05)
	for patron in cast:
		patron.animate(minf(delta, 0.05))
	for i in range(vapor.size()):
		var t: = fposmod(clock * 0.59 + float(i % 3) * 0.33 + float(i / 3) * 0.17, 1.0)
		var puff: = vapor[i]
		puff.position = vapor_base[i] + Vector3(t * 0.25 + sin(t * 5.0) * 0.08, t * 0.84, cos(t * 4.0) * 0.055)
		puff.scale = Vector3(0.15, 0.16, 0.14) + Vector3(0.38, 0.31, 0.37) * t
		(puff.material_override as StandardMaterial3D).albedo_color.a = sin(PI * t) * 0.16
