extends Node3D
# Art and lighting pass for the four Oynkopolis levels.
# A level adds this node once while it builds. After the level is ready it
# swaps the flat backdrop for a sky, sets up key, fill and rim light, adds
# glow and grading, gives decks and walls a surface grain, and fills the
# space beyond the track with scenery that has no collision.
# Colour language: mint = safe or go, gold = pickups and things to use,
# red = danger, pink = the hidden fuse.
# Everything here is original procedural art (no imported assets).
const Art = preload("res://game/art.gd")
const NAMES := ["Oynk","Porkchop","Glitch","Penny","Snort","Truffle","Nibbles","Grumble"]
const DANGER := [Color("ff455f"), Color("ff4969")]
const GOLDS := [Color("ffbf47"), Color("ffb43c")]
# Trim glows enough to bloom but keeps its hue, so mint, gold and red still read.
const TRIM := 1.15

const THEMES := {
	"plant": {
		"top": Color("0b1030"), "horizon": Color("4a3470"), "ground": Color("0d0a1c"), "curve": 0.12,
		"sun": Color("ffd2ae"), "sun_energy": 0.95, "sun_angle": Vector3(-48,-38,0), "disk": 2.0,
		"fill": Color("6f8cff"), "fill_energy": 0.22, "rim": Color("8ff0ff"), "rim_energy": 0.42,
		"ambient": Color("9fb4ff"), "ambient_energy": 0.42, "fog": Color("3a2c63"), "fog_density": 0.009,
		"exposure": 1.02, "saturation": 1.14, "contrast": 1.08, "glow": 0.85, "stars": 380},
	"alley": {
		"top": Color("221a52"), "horizon": Color("ff8f6e"), "ground": Color("1c1030"), "curve": 0.18,
		"sun": Color("ffa27e"), "sun_energy": 0.92, "sun_angle": Vector3(-30,-62,0), "disk": 6.0,
		"fill": Color("7a6bff"), "fill_energy": 0.26, "rim": Color("6ff3e0"), "rim_energy": 0.5,
		"ambient": Color("d7b6f2"), "ambient_energy": 0.38, "fog": Color("8a4f86"), "fog_density": 0.011,
		"exposure": 1.0, "saturation": 1.12, "contrast": 1.07, "glow": 0.9, "stars": 120},
	"rush": {
		"top": Color("3d8ff0"), "horizon": Color("ffe6c4"), "ground": Color("6f6a8a"), "curve": 0.1,
		"sun": Color("fff1d8"), "sun_energy": 1.3, "sun_angle": Vector3(-44,-34,0), "disk": 3.5,
		"fill": Color("8fbfff"), "fill_energy": 0.3, "rim": Color("fff6e0"), "rim_energy": 0.3,
		"ambient": Color("c6dcff"), "ambient_energy": 0.36, "fog": Color("b9cdf5"), "fog_density": 0.0022,
		"exposure": 0.9, "saturation": 1.16, "contrast": 1.06, "glow": 0.5, "stars": 0},
	"run": {
		"top": Color("3f8ef2"), "horizon": Color("ffe1bd"), "ground": Color("6f6a8a"), "curve": 0.11,
		"sun": Color("ffe2b8"), "sun_energy": 1.7, "sun_angle": Vector3(-38,-32,0), "disk": 3.5,
		"fill": Color("7fa8ff"), "fill_energy": 0.22, "rim": Color("fff0d8"), "rim_energy": 0.5,
		"ambient": Color("a9c2ff"), "ambient_energy": 0.3, "fog": Color("9fc0f2"), "fog_density": 0.0075,
		"exposure": 0.82, "saturation": 1.28, "contrast": 1.12, "glow": 0.45, "stars": 0},
	"run_plant": {
		"top": Color("0a1030"), "horizon": Color("5a3a80"), "ground": Color("0d0a1c"), "curve": 0.12,
		"sun": Color("c8d4ff"), "sun_energy": 0.85, "sun_angle": Vector3(-40,-30,0), "disk": 2.0,
		"fill": Color("ff9a5a"), "fill_energy": 0.25, "rim": Color("8ff0ff"), "rim_energy": 0.6,
		"ambient": Color("8fa4ff"), "ambient_energy": 0.42, "fog": Color("2e2656"), "fog_density": 0.009,
		"exposure": 1.0, "saturation": 1.2, "contrast": 1.1, "glow": 0.9, "stars": 380},
	"run_alley": {
		"top": Color("2a1d5e"), "horizon": Color("ff8f6e"), "ground": Color("1c1030"), "curve": 0.16,
		"sun": Color("ffab7e"), "sun_energy": 1.05, "sun_angle": Vector3(-24,-34,0), "disk": 6.0,
		"fill": Color("7a6bff"), "fill_energy": 0.3, "rim": Color("6ff3e0"), "rim_energy": 0.6,
		"ambient": Color("c9a8f2"), "ambient_energy": 0.38, "fog": Color("7a4a86"), "fog_density": 0.009,
		"exposure": 0.95, "saturation": 1.2, "contrast": 1.1, "glow": 0.9, "stars": 120},
	"run_festival": {
		"top": Color("120a30"), "horizon": Color("8b2f9a"), "ground": Color("12081f"), "curve": 0.15,
		"sun": Color("c4b8ff"), "sun_energy": 0.8, "sun_angle": Vector3(-46,-24,0), "disk": 2.5,
		"fill": Color("ff7ad9"), "fill_energy": 0.35, "rim": Color("54efcc"), "rim_energy": 0.6,
		"ambient": Color("c9a8ff"), "ambient_energy": 0.42, "fog": Color("3d1d5e"), "fog_density": 0.01,
		"exposure": 1.0, "saturation": 1.2, "contrast": 1.1, "glow": 0.75, "stars": 300},
	"festival": {
		"top": Color("120a30"), "horizon": Color("7b2b8f"), "ground": Color("12081f"), "curve": 0.15,
		"sun": Color("bdb4ff"), "sun_energy": 0.55, "sun_angle": Vector3(-56,-28,0), "disk": 2.5,
		"fill": Color("ff7ad9"), "fill_energy": 0.3, "rim": Color("54efcc"), "rim_energy": 0.55,
		"ambient": Color("c9a8ff"), "ambient_energy": 0.42, "fog": Color("3d1d5e"), "fog_density": 0.012,
		"exposure": 1.04, "saturation": 1.15, "contrast": 1.08, "glow": 1.0, "stars": 300},
}

var level: Node3D
var theme := "alley"
var cfg: Dictionary
var clock := 0.0
var follow: Array[StandardMaterial3D] = []
var pulses: Array[StandardMaterial3D] = []
var tints := {}
var energies := {}
var window_count := 0
var gate_light: OmniLight3D
var gate_lamp: MeshInstance3D
var sweeps: Array[Node3D] = []
var blinkers: Array[StandardMaterial3D] = []
var birds: Array[Node3D] = []
var rockets: Array[CPUParticles3D] = []
var bobbers: Array[Node3D] = []
var rocket_clock := 0.0
var drifters: Array[Node3D] = []
var chase: Array[StandardMaterial3D] = []
var flicker: Array = []
var rocket_next := 0
var hazard_lights: Array = []
var dressed := {}
var city_count := 0
var grain: NoiseTexture2D
var bumps: NoiseTexture2D
var ready_done := false

func setup(name: String) -> Node3D:
	theme = name
	cfg = THEMES[name]
	return self

func _ready():
	apply.call_deferred()

# Phones and the web build get a lighter version: half the particles, fewer
# stars, no stage-light beams and no anti-aliasing. Desktop gets 2x MSAA.
# Pass --plain-levels after -- to skip this whole pass (for comparisons).
var low := false
var far_z := 0.0
# The sky layers of a run (stars, far skyline, moon, clouds). A long level
# moves them along with the pig so they always stay far ahead.
var sky_parts: Array[Node3D] = []

func particles(n: int) -> int:
	return maxi(4, n/2) if low else n

func apply():
	level = get_parent() as Node3D
	if "--plain-levels" in OS.get_cmdline_user_args(): return
	low = OS.has_feature("mobile") or OS.has_feature("web")
	if low:
		cfg = cfg.duplicate()
		cfg.stars = int(cfg.stars/3)
	elif get_viewport().msaa_3d == Viewport.MSAA_DISABLED:
		get_viewport().msaa_3d = Viewport.MSAA_2X
	make_textures()
	light_and_sky()
	if theme == "plant":
		dress_plant()
	else:
		dress_city()
	ready_done = true

# ---------------------------------------------------------------- sky, light

func light_and_sky():
	for node in level.get_children():
		if node is WorldEnvironment:
			grade(node.environment)
		elif node is DirectionalLight3D:
			var sun := node as DirectionalLight3D
			sun.rotation_degrees = cfg.sun_angle
			sun.light_color = cfg.sun
			sun.light_energy = cfg.sun_energy
			sun.shadow_enabled = true
			sun.shadow_blur = 1.4
			sun.shadow_opacity = 0.82
			sun.directional_shadow_max_distance = 38
			if theme.begins_with("run"):
				# The run's long view would draw every caster four times; two
				# shadow splits close to the pig look the same and cost half.
				sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
				sun.directional_shadow_max_distance = 30
			sun.light_angular_distance = 0.6
	# A soft fill from the camera side and a rim light from behind make the
	# pigs pop off the floor without adding shadows.
	var fill := DirectionalLight3D.new()
	add_child(fill)
	fill.rotation_degrees = Vector3(-24, cfg.sun_angle.y+160, 0)
	fill.light_color = cfg.fill
	fill.light_energy = cfg.fill_energy
	fill.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	var rim := DirectionalLight3D.new()
	add_child(rim)
	rim.rotation_degrees = Vector3(-18, 0, 0)
	rim.light_color = cfg.rim
	rim.light_energy = cfg.rim_energy
	rim.light_specular = 1.2
	rim.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY

func grade(env: Environment):
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = cfg.top
	sky_mat.sky_horizon_color = cfg.horizon
	sky_mat.sky_curve = cfg.curve
	sky_mat.ground_bottom_color = cfg.ground
	sky_mat.ground_horizon_color = cfg.horizon.darkened(0.25)
	sky_mat.ground_curve = 0.06
	sky_mat.sun_angle_max = cfg.disk * 4.0
	sky_mat.sun_curve = 0.12
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = cfg.ambient
	env.ambient_light_energy = cfg.ambient_energy
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = cfg.exposure
	env.tonemap_white = 6.0
	env.fog_enabled = true
	env.fog_light_color = cfg.fog
	env.fog_density = cfg.fog_density
	env.fog_sky_affect = 0.35
	env.fog_aerial_perspective = 0.2
	env.glow_enabled = true
	env.glow_intensity = cfg.glow
	env.glow_strength = 1.0
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.adjustment_enabled = true
	env.adjustment_saturation = cfg.saturation
	env.adjustment_contrast = cfg.contrast
	env.adjustment_brightness = 1.0

# ---------------------------------------------------------------- materials

func make_textures():
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.012
	noise.fractal_octaves = 5
	noise.seed = 7
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.9,0.9,0.91))
	ramp.set_color(1, Color(1,1,1))
	grain = NoiseTexture2D.new()
	grain.width = 256
	grain.height = 256
	grain.seamless = true
	grain.noise = noise
	grain.color_ramp = ramp
	var fine := FastNoiseLite.new()
	fine.noise_type = FastNoiseLite.TYPE_CELLULAR
	fine.frequency = 0.05
	fine.seed = 11
	bumps = NoiseTexture2D.new()
	bumps.width = 256
	bumps.height = 256
	bumps.seamless = true
	bumps.as_normal_map = true
	bumps.bump_strength = 3.0
	bumps.noise = fine

func textured(mat: StandardMaterial3D, scale: float, rough: float):
	mat.albedo_texture = grain
	mat.normal_enabled = true
	mat.normal_texture = bumps
	mat.normal_scale = 0.22
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_scale = Vector3.ONE*scale
	mat.uv1_triplanar_sharpness = 4.0
	mat.roughness = rough

func is_actor(node: Node) -> bool:
	if node == level.get("hero") or node is Skeleton3D or node is AnimationPlayer: return true
	if node.name in NAMES: return true
	for c in node.get_children():
		if c is AnimationPlayer: return true
	return false

func near(a: Color, list: Array) -> bool:
	for c in list:
		if absf(a.r-c.r)+absf(a.g-c.g)+absf(a.b-c.b) < 0.06: return true
	return false

# Lit trim (unshaded strips, rings, windows) becomes emissive so it blooms.
# Its emission follows its colour every frame, so a lamp that turns from red
# to mint keeps glowing in its new colour.
func glow_up(root: Node, surfaces: bool):
	if is_actor(root) or root == self: return
	if root is MeshInstance3D and not dressed.has(root):
		dressed[root] = true
		var mesh := root as MeshInstance3D
		var mat := mesh.material_override as StandardMaterial3D
		if mat and mat.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
			if mat.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
				# Lit like a lamp: no diffuse, specular or ambient, only its own
				# glow, so the colour stays true and can bloom. Its albedo is left
				# alone because the level code and tests read it.
				mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
				mat.metallic = 1.0
				mat.roughness = 1.0
				mat.metallic_specular = 0.0
				mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
				mat.disable_ambient_light = true
				mat.disable_receive_shadows = true
				mat.emission_enabled = true
				mat.emission = mat.albedo_color
				mat.emission_energy_multiplier = TRIM
				if is_window(mesh): light_window(mat)
				follow.append(mat)
				if near(mat.albedo_color, DANGER): pulses.append(mat)
			elif mat.emission_enabled:
				mat.emission_energy_multiplier = maxf(mat.emission_energy_multiplier, 0.9)
			elif surfaces and mesh.mesh is BoxMesh:
				var size: Vector3 = (mesh.mesh as BoxMesh).size * mesh.scale
				var big := maxf(size.x, maxf(size.y, size.z))
				if big > 2.0 and mat.metallic < 0.5:
					textured(mat, 0.22, 0.82)
	for c in root.get_children():
		glow_up(c, surfaces)

# Window panes glow softer than trim and vary from room to room.
# Platform edges: a soft shadow just inside the rim on top, and a thin glow
# band on the side faces, so each platform's outline reads against the drop.
func edge_deck(body: StaticBody3D):
	var shape: CollisionShape3D = null
	for c in body.get_children():
		if c is CollisionShape3D: shape = c
	if shape == null or not (shape.shape is BoxShape3D): return
	var size: Vector3 = (shape.shape as BoxShape3D).size
	var w := size.x
	var l := size.z
	var shade := StandardMaterial3D.new()
	shade.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shade.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shade.albedo_color = Color(0.02,0.0,0.06,0.3)
	shade.albedo_texture = edge_fade()
	shade.disable_receive_shadows = true
	for side: int in [-1,1]:
		var strip := PlaneMesh.new()
		strip.size = Vector2(0.44, l-0.1)
		var a := Art.shape(body, strip, Vector3(side*(w*0.5-0.28),0.303,0), Color.WHITE)
		a.material_override = shade
		a.rotation.y = 0.0 if side > 0 else PI
		a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		dressed[a] = true
	var glow := soft(EDGE.get(theme, Color.WHITE), 0.9)
	glow.disable_ambient_light = true
	for side: int in [-1,1]:
		for b: MeshInstance3D in [Art.box(body, Vector3(side*(w*0.5+0.004),0.12,0), Vector3(0.01,0.05,l), Color.WHITE),
				Art.box(body, Vector3(0,0.12,side*(l*0.5+0.004)), Vector3(w,0.05,0.01), Color.WHITE)]:
			b.material_override = glow
			b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			dressed[b] = true

var fade_tex: GradientTexture2D
func edge_fade() -> GradientTexture2D:
	if fade_tex: return fade_tex
	var g := Gradient.new()
	g.set_color(0, Color(1,1,1,0))
	g.set_color(1, Color(1,1,1,1))
	fade_tex = GradientTexture2D.new()
	fade_tex.gradient = g
	fade_tex.width = 64
	fade_tex.height = 4
	return fade_tex

func is_window(mesh: MeshInstance3D) -> bool:
	if not (mesh.get_parent() is MeshInstance3D and mesh.mesh is BoxMesh): return false
	var size: Vector3 = (mesh.mesh as BoxMesh).size
	return minf(size.x, minf(size.y, size.z)) < 0.1 and maxf(size.x, maxf(size.y, size.z)) >= 0.8

func light_window(mat: StandardMaterial3D):
	window_count += 1
	var day := theme == "rush"
	var warm := [Color(1.0,0.82,0.58), Color(1.0,0.92,0.78), Color(0.72,0.86,1.0), Color(1.0,0.7,0.62), Color(0.35,0.3,0.4)]
	var cool := [Color(0.62,0.78,0.95), Color(0.78,0.88,1.0), Color(0.9,0.95,1.0)]
	var pick: Color = cool[window_count % cool.size()] if day else warm[(window_count*7) % warm.size()]
	tints[mat] = pick
	energies[mat] = 0.32 if day else 0.75
	mat.emission_energy_multiplier = energies[mat]

func soft(color: Color, energy := 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.7
	if energy > 0:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = energy
	return mat

func lamp(parent: Node3D, at: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	parent.add_child(l)
	l.position = at
	l.light_color = color
	l.light_energy = energy
	l.omni_range = reach
	l.omni_attenuation = 1.6
	l.shadow_enabled = false
	return l

# One draw call for many copies of a mesh.
func scatter(mesh: Mesh, mat: Material, spots: Array, shadows := false) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = spots.size()
	for i in range(spots.size()):
		mm.set_instance_transform(i, spots[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node

func spot(at: Vector3, size: Vector3, yaw := 0.0, pitch := 0.0) -> Transform3D:
	var basis := Basis.from_euler(Vector3(pitch, yaw, 0)).scaled(size)
	return Transform3D(basis, at)

func box_mesh() -> BoxMesh:
	var m := BoxMesh.new()
	m.size = Vector3.ONE
	return m

func ball_mesh(segments := 10) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = 0.5
	m.height = 1.0
	m.radial_segments = segments
	m.rings = maxi(4, segments/2)
	return m

# ---------------------------------------------------------------- backdrops

func stars(count: int):
	if count <= 0: return
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var spots := []
	for i in range(count):
		var yaw := rng.randf_range(-1.4, 1.4)
		var up := rng.randf_range(0.12, 1.1)
		var dir := Vector3(sin(yaw)*cos(up), sin(up), -cos(yaw)*cos(up))
		var s := rng.randf_range(0.12, 0.34)
		spots.append(spot(dir*120.0, Vector3.ONE*s))
	var mat := soft(Color("fff4e0"), 3.0)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.disable_fog = true
	scatter(ball_mesh(4), mat, spots)

# Depth on the horizon: a far silhouette layer, a band of city glow and,
# at night, a moon with a soft halo. In the morning the sun gets a halo.
func horizon():
	var night := theme != "rush"
	var rng := RandomNumberGenerator.new()
	rng.seed = 61
	var far := []
	var x := -110.0
	while x < 110.0:
		var w := rng.randf_range(6.0, 12.0)
		var h := rng.randf_range(10.0, 34.0)
		far.append(spot(Vector3(x, h*0.5-8.0, -88.0+far_z-rng.randf_range(0,10)), Vector3(w, h, 8)))
		x += w + rng.randf_range(0.0, 3.0)
	var shade: Color = cfg.horizon.darkened(0.55) if night else cfg.horizon.darkened(0.12).lerp(Color("9fb4dd"), 0.5)
	var far_mat := soft(shade)
	far_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	scatter(box_mesh(), far_mat, far)
	var band := QuadMesh.new()
	band.size = Vector2(260, 26)
	var band_mat := StandardMaterial3D.new()
	band_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	band_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	band_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	band_mat.disable_fog = true
	var g := Gradient.new()
	g.set_color(0, Color(1,1,1,0))
	g.add_point(0.55, Color(1,1,1,1))
	g.set_color(1, Color(1,1,1,0))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill_from = Vector2(0,1)
	tex.fill_to = Vector2(0,0)
	tex.width = 4
	tex.height = 64
	band_mat.albedo_texture = tex
	var glow: Color = cfg.horizon
	band_mat.albedo_color = Color(glow.r, glow.g, glow.b, 0.22 if night else 0.12)
	Art.shape(self, band, Vector3(0,4,-96+far_z), Color.WHITE).material_override = band_mat
	var halo_at := Vector3(-30,34,-95) if night else Vector3(8,9,-29)
	if theme.begins_with("run"): halo_at = Vector3(-30,38,-230)
	if night:
		var moon := Art.oval(self, halo_at, Vector3.ONE*3.2, Color("fff1d6"), 0.0, 2.2)
		moon.material_override.disable_fog = true
		moon.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var halo := QuadMesh.new()
	halo.size = Vector2.ONE*(26.0 if night else 14.0)
	var halo_mat := StandardMaterial3D.new()
	halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	halo_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	halo_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	halo_mat.albedo_texture = puff_texture()
	halo_mat.disable_fog = true
	halo_mat.albedo_color = Color(1.0,0.92,0.8,0.35) if night else Color(1.0,0.95,0.8,0.45)
	Art.shape(self, halo, halo_at+Vector3(0,0,0.5), Color.WHITE).material_override = halo_mat

func clouds(color: Color, count: int, height: float, depth: float):
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var spots := []
	for i in range(count):
		var center := Vector3(rng.randf_range(-70,70), height+rng.randf_range(-4,6), depth-rng.randf_range(0,30))
		for k in range(5):
			var w := rng.randf_range(4.5, 9.0)
			spots.append(spot(center+Vector3((k-2)*w*0.45, rng.randf_range(-0.6,1.4), rng.randf_range(-1,1)), Vector3(w*1.5, w*0.55, w*0.8)))
	var mat := soft(color)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	drifters.append(scatter(ball_mesh(12), mat, spots))

func far_skyline(body: Color, windows: Color, depth: float, lit: float):
	var rng := RandomNumberGenerator.new()
	rng.seed = 17
	var towers := []
	var panes := []
	var x := -70.0
	while x < 70.0:
		var w := rng.randf_range(4.0, 8.0)
		var h := rng.randf_range(8.0, 26.0)
		var z := depth - rng.randf_range(0, 12)
		towers.append(spot(Vector3(x, h*0.5-6.0, z), Vector3(w, h, 6)))
		var rows := int(h/1.6)
		for r in range(rows):
			if rng.randf() < lit:
				panes.append(spot(Vector3(x+rng.randf_range(-w*0.25,w*0.25), r*1.6-4.6, z+3.02), Vector3(w*rng.randf_range(0.2,0.5), 0.45, 0.05)))
		x += w + rng.randf_range(0.3, 2.5)
	var tower_mat := soft(body)
	textured(tower_mat, 0.08, 0.9)
	scatter(box_mesh(), tower_mat, towers)
	if panes.size() > 0:
		scatter(box_mesh(), soft(windows, 2.2), panes)

# ---------------------------------------------------------------- city levels

func dress_city():
	var city: Node3D = level.get("city")
	if theme.begins_with("run"):
		# The runs build their own world; only the sky, far layers and light pass here.
		far_z = -150.0
		var before := get_child_count()
		stars(cfg.stars)
		horizon()
		if theme == "run": clouds(Color("fffaf2"), 12, 26, -150)
		elif theme == "run_alley": clouds(Color("ff9e8c"), 8, 28, -150)
		else: clouds(Color("3c3466"), 6, 30, -150)
		for i in range(before, get_child_count()):
			if get_child(i) is Node3D: sky_parts.append(get_child(i))
		if theme == "run_festival": fireworks()
		glow_up(level, false)
		accents(city)
		return
	stars(cfg.stars)
	horizon()
	match theme:
		"alley":
			far_skyline(Color("2c2350"), Color("ffcf8a"), -48, 0.45)
			clouds(Color("ff9e8c"), 6, 22, -70)
		"rush":
			far_skyline(Color("7d93c4"), Color("ffffff"), -50, 0.0)
			clouds(Color("fffaf2"), 9, 20, -62)
		"festival":
			far_skyline(Color("1f1340"), Color("ff9fe8"), -48, 0.35)
	retint_decks(city)
	glow_up(city, true)
	glow_up(level, false)
	street(city)
	city_count = city.get_child_count()
	accents(city)
	if theme == "alley": alley_props()
	elif theme == "rush":
		rush_props()
		rush_life()
	elif theme == "festival": festival_props()

func retint_decks(city: Node3D):
	for body in city.get_children():
		if body is StaticBody3D:
			dressed[body] = true
			dress_deck(body)

const EDGE := {"alley": Color("ff7aa2"), "rush": Color("ffc857"), "festival": Color("c48cff")}

func dress_deck(body: StaticBody3D):
	edge_deck(body)
	for part in body.get_children():
		if part is MeshInstance3D and absf(part.position.y-0.236) < 0.01:
			var mat := part.material_override as StandardMaterial3D
			if theme == "festival" and absf(mat.albedo_color.h-Color("865563").h) < 0.04:
				mat.albedo_color = Color("4a3a7e").lightened(0.06*(int(part.position.z*1.3)%2))
			textured(mat, 1.4, 0.72)
			dressed[part] = true

# The street below the decks gives the gaps real depth.
func street(city: Node3D):
	var day := theme == "rush"
	var asphalt := soft(Color("2b2f44") if day else Color("1a1729"))
	textured(asphalt, 0.3, 0.9)
	Art.box(self, Vector3(0,-5.27,0), Vector3(9,0.06,72), Color.WHITE).material_override = asphalt
	for s: int in [-1,1]:
		var curb := Art.box(self, Vector3(s*5.3,-5.15,0), Vector3(1.6,0.3,72), Color("8d8aa5") if day else Color("3b3558"))
		textured(curb.material_override, 0.4, 0.85)
	var dash := []
	for i in range(18):
		dash.append(spot(Vector3(0,-5.23,-34+i*4.0), Vector3(0.16,0.02,1.6)))
	scatter(box_mesh(), soft(Color("ffd27a"), 0.0 if day else 1.2), dash)
	# Street lamps and parked cars, no collision.
	var heads := []
	var posts := []
	for s: int in [-1,1]:
		for i in range(6):
			var z := 14.0 - i*6.0 + s*1.5
			posts.append(spot(Vector3(s*5.6,-3.8,z), Vector3(0.12,2.8,0.12)))
			heads.append(spot(Vector3(s*5.3,-2.42,z), Vector3(0.5,0.09,0.22)))
	scatter(box_mesh(), soft(Color("1c2238")), posts)
	scatter(box_mesh(), soft(Color("ffd9a0"), 0.3 if day else 1.4), heads)
	var colors := [Color("ff6f61"),Color("54c6ef"),Color("ffd166"),Color("8e7dff"),Color("6fe3a6"),Color("ff9ad5")]
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in range(7):
		var lane := -2.3 if i%2==0 else 2.3
		car(Vector3(lane,-5.24,15.0-i*5.2+rng.randf_range(-1,1)), colors[i%colors.size()], lane > 0)
	park_cars()
	if not day:
		# Glowing manholes and puddles of lamplight.
		var pools := []
		for s: int in [-1,1]:
			for i in range(6):
				pools.append(spot(Vector3(s*4.3,-5.235,14.0-i*6.0+s*1.5), Vector3(2.4,0.01,2.4)))
		var pool_mat := soft(Color("ffcf7a"), 0.9)
		pool_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		pool_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		pool_mat.albedo_color = Color(1.0,0.8,0.5,0.16)
		pool_mat.emission = Color(1.0,0.75,0.4)
		pool_mat.emission_energy_multiplier = 0.4
		pool_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var disc := CylinderMesh.new()
		disc.top_radius = 0.5
		disc.bottom_radius = 0.5
		disc.height = 1.0
		scatter(disc, pool_mat, pools)

# Parked cars, batched: six draw calls for the whole street.
var car_parts := {}

func car(at: Vector3, color: Color, flip: bool):
	var base := Transform3D(Basis(Vector3.UP, PI if flip else 0.0), at)
	var parts := [["body", Vector3(0,0.42,0), Vector3(1.55,0.5,3.2), color],
		["body", Vector3(0,0.86,-0.15), Vector3(1.32,0.42,1.7), color.darkened(0.15)],
		["glass", Vector3(0,0.86,-0.15), Vector3(1.36,0.3,1.5), Color.WHITE]]
	for x: float in [-0.72,0.72]:
		for z: float in [-1.05,1.05]:
			parts.append(["wheel", Vector3(x,0.24,z), Vector3(0.2,0.54,0.54), Color.WHITE])
	for x: float in [-0.5,0.5]:
		parts.append(["head", Vector3(x,0.48,1.61), Vector3(0.32,0.12,0.04), Color.WHITE])
		parts.append(["tail", Vector3(x,0.48,-1.61), Vector3(0.3,0.1,0.04), Color.WHITE])
	for part in parts:
		var kind: String = part[0]
		if not car_parts.has(kind): car_parts[kind] = []
		car_parts[kind].append([base * Transform3D(Basis().scaled(part[2]), part[1]), part[3]])

func park_cars():
	var looks := {"body": soft(Color.WHITE), "glass": soft(Color("1c2a44")), "wheel": soft(Color("15151f")),
		"head": soft(Color("fff4d6"), 2.5), "tail": soft(Color("ff3355"), 2.0)}
	looks.body.vertex_color_use_as_albedo = true
	looks.body.metallic = 0.35
	looks.body.roughness = 0.3
	looks.glass.metallic = 0.6
	looks.glass.roughness = 0.12
	for kind in car_parts:
		var list: Array = car_parts[kind]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = kind == "body"
		mm.mesh = box_mesh()
		mm.instance_count = list.size()
		for i in range(list.size()):
			mm.set_instance_transform(i, list[i][0])
			if kind == "body": mm.set_instance_color(i, list[i][1])
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.material_override = looks[kind]
		add_child(node)

func accents(city: Node3D):
	var gold: Color = GOLDS[0]
	for token in city.get("pickups"):
		lamp(token, Vector3.ZERO, gold, 0.9, 2.4)
		sparkle(token, gold)
	var fuse: Node3D = city.get("fuse")
	if fuse:
		lamp(fuse, Vector3.ZERO, Color("ff8bf0"), 1.1, 2.6)
		sparkle(fuse, Color("ff8bf0"))
	var lamps: Array = city.get("exit_lamps")
	if lamps.size() > 0:
		gate_lamp = lamps[0]
		gate_light = lamp(self, city.get("exit_point") + Vector3(0,2.0,1.2), Color("ff455f"), 2.0, 5.5)
	# Hazards get their own red light so they read from a distance.
	if theme == "alley":
		var steam: Node3D = level.get("steam")
		var grate: MeshInstance3D = level.get("grate")
		hazard_lights.append([lamp(steam, Vector3(0,0.6,0), Color("ff455f"), 1.6, 3.2), grate])
		lamp(level.get("bot"), Vector3(0,0.7,0), Color("ff5a46"), 1.2, 2.6)
	elif theme == "rush":
		lamp(level.get("beam"), Vector3(0,0.3,0), Color("ff455f"), 1.8, 3.4)
	elif theme == "festival":
		lamp(level.get("float_cart"), Vector3(0,0.9,0), Color("ffbf47"), 1.4, 2.8)

# Tiny glowing motes drift up around anything worth collecting.
func sparkle(owner: Node3D, color: Color):
	var motes := CPUParticles3D.new()
	owner.add_child(motes)
	var s := owner.scale
	motes.scale = Vector3(1.0/maxf(s.x,0.01), 1.0/maxf(s.y,0.01), 1.0/maxf(s.z,0.01))
	motes.amount = particles(10)
	motes.lifetime = 1.4
	motes.preprocess = 1.4
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE_SURFACE
	motes.emission_sphere_radius = 0.42
	motes.direction = Vector3.UP
	motes.spread = 20
	motes.gravity = Vector3(0,0.5,0)
	motes.initial_velocity_min = 0.1
	motes.initial_velocity_max = 0.35
	motes.scale_amount_min = 0.5
	motes.scale_amount_max = 1.0
	var fade := Gradient.new()
	fade.set_color(0, Color(color.r*3.0,color.g*3.0,color.b*3.0,1))
	fade.set_color(1, Color(color.r,color.g,color.b,0))
	motes.color_ramp = fade
	var quad := QuadMesh.new()
	quad.size = Vector2(0.07,0.07)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.vertex_color_use_as_albedo = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.albedo_texture = puff_texture()
	quad.material = mat
	motes.mesh = quad

func string_lights(z_list: Array, height: float, colors: Array):
	var wire := []
	var bulbs := {}
	for c in colors: bulbs[c] = []
	for z: float in z_list:
		var prev := Vector3.ZERO
		for i in range(15):
			var t := float(i)/14.0
			var x := lerpf(-8.4, 8.4, t)
			var y := height - 0.9*(1.0-pow(2.0*t-1.0, 2.0))
			var at := Vector3(x, y, z)
			bulbs[colors[i%colors.size()]].append(spot(at, Vector3.ONE*0.2))
			if i > 0:
				var mid := (at+prev)*0.5
				var d := at-prev
				wire.append(Transform3D(Basis.from_euler(Vector3(0,0,atan2(d.y,d.x))).scaled(Vector3(d.length(),0.025,0.025)), mid))
			prev = at
	scatter(box_mesh(), soft(Color("141022")), wire)
	for c in colors:
		var bulb_mat := soft(c, 3.2)
		chase.append(bulb_mat)
		scatter(ball_mesh(6), bulb_mat, bulbs[c])

func neon(text: String, at: Vector3, side: int, color: Color, size := 64, flickers := false):
	var sign := Label3D.new()
	add_child(sign)
	sign.text = text
	sign.font_size = size
	sign.pixel_size = 0.012
	sign.modulate = Color(color.r*2.2, color.g*2.2, color.b*2.2)
	sign.outline_size = 10
	sign.outline_modulate = color.darkened(0.55)
	sign.position = at
	sign.rotation.y = -side*PI/2
	sign.shaded = false
	sign.double_sided = false
	sign.fixed_size = false
	# A thin glowing frame around the sign.
	var w := text.length()*size*0.012*0.62
	for y in [-0.42,0.42]:
		var bar := Art.box(self, at+Vector3(side*0.03,y*size/64.0,0), Vector3(0.05,0.05,w+0.4), color)
		bar.material_override = soft(color, 2.6)
		if flickers: flicker.append([sign, bar.material_override, sign.modulate])

func alley_props():
	string_lights([8.0, -1.0, -9.5], 4.7, [Color("ffd27a"), Color("ff7aa2"), Color("7af3e0")])
	neon("OINK DELI", Vector3(-8.5,3.1,6.5), -1, Color("ff5fa2"))
	neon("24 HR BUNS", Vector3(8.5,3.0,-3.5), 1, Color("54efcc"), 64, true)
	neon("SNOUT & CO", Vector3(-8.5,3.2,-12.5), -1, Color("ffbf47"), 56)
	# Air conditioners, pipes and bins on the alley walls.
	var units := []
	var pipes := []
	for s: int in [-1,1]:
		for i in range(5):
			var z := 12.0 - i*6.5 + s*2.0
			units.append(spot(Vector3(s*8.25,1.2+0.9*(i%2),z), Vector3(0.7,0.6,1.0)))
			pipes.append(spot(Vector3(s*8.55,0.0,z+1.4), Vector3(0.14,9.0,0.14)))
	var metal := soft(Color("8c90a8"))
	metal.metallic = 0.6
	metal.roughness = 0.4
	scatter(box_mesh(), metal, units, true)
	scatter(box_mesh(), soft(Color("3b3560")), pipes)
	steam_vents([Vector3(-2.5,-5.2,6.2), Vector3(2.6,-5.2,-6.0), Vector3(-1.5,-5.2,-15.0)], Color(1,0.85,0.95,0.22))
	fire_escapes([[-1,12.5],[1,2.5],[-1,-7.5],[1,-15.0]])
	street_clutter()

# Fire escapes on the alley walls: two landings, rails and a slanted stair.
func fire_escapes(where: Array):
	var decks := []
	var rails := []
	var stairs := []
	for w in where:
		var side: int = w[0]
		var z: float = w[1]
		for y: float in [0.6, 2.8]:
			decks.append(spot(Vector3(side*7.95,y,z), Vector3(1.2,0.08,3.0)))
			rails.append(spot(Vector3(side*7.37,y+0.5,z), Vector3(0.05,0.05,3.0)))
			for k in range(5):
				rails.append(spot(Vector3(side*7.37,y+0.25,z-1.45+k*0.725), Vector3(0.05,0.5,0.05)))
		stairs.append(Transform3D(Basis.from_euler(Vector3(0.79,0,0)).scaled(Vector3(0.9,0.06,3.1)), Vector3(side*7.95,1.7,z)))
	var iron := soft(Color("2a2140"))
	iron.metallic = 0.6
	iron.roughness = 0.5
	scatter(box_mesh(), iron, decks, true)
	scatter(box_mesh(), iron, rails)
	scatter(box_mesh(), iron, stairs, true)

func street_clutter():
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	var bins := []
	var lids := []
	var crates := []
	var bags := []
	for i in range(6):
		var side := -1.0 if i%2==0 else 1.0
		var z := 13.0 - i*5.5
		bins.append(spot(Vector3(side*4.1,-4.55,z), Vector3(1.0,1.1,1.9)))
		lids.append(spot(Vector3(side*4.1,-3.97,z), Vector3(1.06,0.08,1.96), 0.0, 0.08))
		for k in range(3):
			crates.append(spot(Vector3(side*4.2+rng.randf_range(-0.2,0.2),-4.75+k*0.62,z+2.0), Vector3(0.6,0.6,0.6), rng.randf_range(-0.4,0.4)))
		for k in range(4):
			bags.append(spot(Vector3(side*4.5+rng.randf_range(-0.3,0.3),-4.85,z-1.6+rng.randf_range(-0.4,0.4)), Vector3(0.6,0.42,0.55), rng.randf_range(0,3)))
	scatter(box_mesh(), soft(Color("2f7a66")), bins, true)
	scatter(box_mesh(), soft(Color("1f4f45")), lids)
	var wood := soft(Color("a8794c"))
	textured(wood, 1.5, 0.9)
	scatter(box_mesh(), wood, crates, true)
	scatter(ball_mesh(8), soft(Color("1b1a26")), bags)

func steam_vents(spots: Array, tint: Color):
	for at in spots:
		var puff := CPUParticles3D.new()
		add_child(puff)
		puff.position = at
		puff.amount = particles(14)
		puff.lifetime = 3.2
		puff.preprocess = 3.0
		puff.direction = Vector3.UP
		puff.spread = 12
		puff.gravity = Vector3(0,0.35,0)
		puff.initial_velocity_min = 0.8
		puff.initial_velocity_max = 1.4
		puff.scale_amount_min = 0.9
		puff.scale_amount_max = 1.8
		var grow := Curve.new()
		grow.add_point(Vector2(0,0.4))
		grow.add_point(Vector2(1,1.6))
		puff.scale_amount_curve = grow
		var fade := Gradient.new()
		fade.set_color(0, tint)
		fade.set_color(1, Color(tint.r,tint.g,tint.b,0))
		puff.color_ramp = fade
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE
		var mat := StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.vertex_color_use_as_albedo = true
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		mat.albedo_texture = puff_texture()
		quad.material = mat
		puff.mesh = quad

func puff_texture() -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1,1,1,1))
	g.set_color(1, Color(1,1,1,0))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5,0.5)
	tex.fill_to = Vector2(1.0,0.5)
	tex.width = 64
	tex.height = 64
	return tex

func rush_props():
	# Rooftop gardens and water towers in the morning sun.
	var trunks := []
	var crowns := []
	var crowns_light := []
	for s: int in [-1,1]:
		for i in range(6):
			var z := 13.0 - i*6.0 + s*1.2
			var x := s*9.2
			trunks.append(spot(Vector3(x,2.9,z), Vector3(0.18,0.9,0.18)))
			crowns.append(spot(Vector3(x,3.75,z), Vector3(1.4,1.2,1.4)))
			crowns_light.append(spot(Vector3(x-s*0.25,4.25,z+0.2), Vector3(0.9,0.8,0.9)))
	scatter(box_mesh(), soft(Color("7a4f3a")), trunks, true)
	scatter(ball_mesh(10), soft(Color("3fae6a")), crowns, true)
	scatter(ball_mesh(10), soft(Color("7fd88a")), crowns_light, true)
	# Water towers stand on two of the far rooftops.
	for base: Vector3 in [Vector3(-10.65,3.0,-27.0), Vector3(10.65,0.0,-27.0)]:
		var at := base + Vector3.UP*3.2
		var tank := Art.cylinder(self, at, 1.3, 2.4, Color("b77a52"))
		tank.material_override.metallic = 0.0
		textured(tank.material_override, 0.5, 0.8)
		Art.shape(self, cone_mesh(1.5, 1.0), at+Vector3.UP*1.7, Color("8a4f3a"))
		for k in range(4):
			var a := TAU*k/4.0+0.4
			Art.box(self, base+Vector3(cos(a)*1.0,1.0,sin(a)*1.0), Vector3(0.12,2.0,0.12), Color("4a3a44"))
	for i in range(6):
		var bird := Node3D.new()
		add_child(bird)
		for s: int in [-1,1]:
			var wing := Art.box(bird, Vector3(s*0.22,0,0), Vector3(0.42,0.04,0.12), Color("2a2a3c"))
			wing.name = "Wing%d" % (s+1)
		bird.position = Vector3(-30+i*9.0, 9.0+i%3*1.5, -18-i*2.0)
		birds.append(bird)

func rush_life():
	# Flower boxes under the windows.
	var boxes := []
	var petals := {Color("ff6f91"): [], Color("ffd166"): [], Color("ffffff"): [], Color("b28dff"): []}
	var keys := petals.keys()
	var leaves := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	for side: int in [-1,1]:
		for i in range(8):
			var z := 15.0 - i*5.0
			for col: int in [-1,1]:
				var at := Vector3(side*8.45, 0.25, z+1.02*col)
				boxes.append(spot(at, Vector3(0.35,0.22,1.3)))
				for k in range(5):
					leaves.append(spot(at+Vector3(0,0.16,-0.5+k*0.25), Vector3(0.3,0.18,0.24)))
					petals[keys[rng.randi()%keys.size()]].append(spot(at+Vector3(rng.randf_range(-0.08,0.08),0.28,-0.5+k*0.25), Vector3.ONE*0.11))
	scatter(box_mesh(), soft(Color("c0563d")), boxes, true)
	scatter(ball_mesh(6), soft(Color("3fae6a")), leaves)
	for c in keys:
		scatter(ball_mesh(6), soft(c, 0.15), petals[c])
	# Bright pennants strung along the rails.
	var colors := [Color("ff6f91"), Color("ffd166"), Color("54c6ef"), Color("6fe3a6")]
	var flags := {}
	for c in colors: flags[c] = []
	for side: int in [-1,1]:
		for i in range(40):
			var z := 16.0 - i*0.9
			flags[colors[i%4]].append(Transform3D(Basis.from_euler(Vector3(0,PI/2,PI/4)).scaled(Vector3(0.22,0.22,0.02)), Vector3(side*7.55,0.95,z)))
	for c in colors:
		scatter(box_mesh(), soft(c, 0.1), flags[c])
	# A hot air balloon drifting far off.
	var balloon := Node3D.new()
	add_child(balloon)
	balloon.position = Vector3(-26,17,-48)
	var envelope := Art.oval(balloon, Vector3.ZERO, Vector3(2.4,2.9,2.4), Color("ff8a5c"))
	for k in range(4):
		var band := Art.cylinder(balloon, Vector3(0,-1.4+k*0.9,0), 2.4-absf(k-1.5)*0.45, 0.35, [Color("ffd166"),Color("54c6ef")][k%2])
		band.material_override.metallic = 0.0
	Art.box(balloon, Vector3(0,-3.6,0), Vector3(0.8,0.6,0.8), Color("8a5a3a"))
	envelope.material_override.roughness = 0.8
	balloon.set_meta("drift", true)
	birds.append(balloon)

func cone_mesh(radius: float, height: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = 0.0
	m.bottom_radius = radius
	m.height = height
	m.radial_segments = 16
	return m

func festival_props():
	string_lights([6.2, 1.0, -4.0, -9.4], 4.8, [Color("ff7ad9"), Color("ffd166"), Color("54efcc"), Color("c48cff")])
	neon("OINKFEST", Vector3(-8.5,3.4,1.5), -1, Color("ff7ad9"), 72)
	neon("PARADE", Vector3(8.5,3.2,-8.0), 1, Color("54efcc"), 64, true)
	# A light truss over the festival gate.
	var gate: Vector3 = level.get("city").get("exit_point")
	var truss := soft(Color("2a2450"))
	truss.metallic = 0.7
	truss.roughness = 0.35
	for s: int in [-1,1]:
		Art.box(self, gate+Vector3(s*2.4,2.4,-0.6), Vector3(0.22,4.8,0.22), Color.WHITE).material_override = truss
	Art.box(self, gate+Vector3(0,4.8,-0.6), Vector3(5.1,0.24,0.24), Color.WHITE).material_override = truss
	for i in range(5):
		var can := Art.cylinder(self, gate+Vector3(-1.8+i*0.9,4.55,-0.4), 0.16, 0.3, Color("ffffff"))
		can.material_override = soft([Color("ff7ad9"),Color("ffd166"),Color("54efcc"),Color("c48cff"),Color("ff7ad9")][i], 3.5)
	# Sweeping stage lights with soft beams.
	var colors := [Color("ff7ad9"), Color("54efcc"), Color("ffd166"), Color("c48cff")]
	var spots := [Vector3(-8.2,6.0,8.0), Vector3(8.2,6.0,2.0), Vector3(-8.2,6.0,-6.0), Vector3(8.2,6.0,-12.0)]
	for i in range(4):
		var rig := Node3D.new()
		add_child(rig)
		rig.position = spots[i]
		var light := SpotLight3D.new()
		rig.add_child(light)
		light.light_color = colors[i]
		light.light_energy = 3.0
		light.spot_range = 14
		light.spot_angle = 16
		light.spot_attenuation = 0.8
		light.shadow_enabled = false
		var cone := CylinderMesh.new()
		cone.top_radius = 0.08
		cone.bottom_radius = 1.9
		cone.height = 9.0
		var beam_mat := StandardMaterial3D.new()
		beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		beam_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		beam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		beam_mat.albedo_color = Color(colors[i].r, colors[i].g, colors[i].b, 0.07)
		beam_mat.disable_receive_shadows = true
		var beam := Art.shape(rig, cone, Vector3(0,0,-4.5), Color.WHITE)
		beam.visible = not low
		beam.material_override = beam_mat
		beam.rotation.x = PI/2
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		Art.cylinder(rig, Vector3.ZERO, 0.28, 0.5, Color("221c3a")).rotation.x = PI/2
		rig.set_meta("phase", i*1.7)
		rig.set_meta("side", -1.0 if spots[i].x < 0 else 1.0)
		sweeps.append(rig)
	confetti()
	fireworks()
	balloons()

func fireworks():
	var colors := [Color("ff7ad9"), Color("ffd166"), Color("54efcc"), Color("c48cff"), Color("ff9f5a")]
	for i in range(5):
		var burst := CPUParticles3D.new()
		add_child(burst)
		burst.emitting = false
		burst.one_shot = true
		burst.explosiveness = 0.95
		burst.amount = particles(70)
		burst.lifetime = 1.8
		burst.direction = Vector3.UP
		burst.spread = 180
		burst.initial_velocity_min = 5.0
		burst.initial_velocity_max = 6.5
		burst.gravity = Vector3(0,-2.2,0)
		burst.damping_min = 1.5
		burst.damping_max = 2.5
		var c: Color = colors[i]
		var fade := Gradient.new()
		fade.set_color(0, Color(c.r*4.0,c.g*4.0,c.b*4.0,1))
		fade.set_color(1, Color(c.r,c.g,c.b,0))
		burst.color_ramp = fade
		var quad := QuadMesh.new()
		quad.size = Vector2(0.55,0.55)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.vertex_color_use_as_albedo = true
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		mat.albedo_texture = puff_texture()
		mat.disable_fog = true
		quad.material = mat
		burst.mesh = quad
		rockets.append(burst)

func balloons():
	var colors := [Color("ff7ad9"), Color("ffd166"), Color("54efcc"), Color("c48cff")]
	var string_mat := soft(Color("e8dcff"))
	for i in range(10):
		var side := -1.0 if i%2==0 else 1.0
		var root := Node3D.new()
		add_child(root)
		root.position = Vector3(side*(5.6+0.3*(i%3)), 1.6+0.25*(i%4), 14.0-i*3.1)
		var b := Art.oval(root, Vector3.ZERO, Vector3(0.26,0.32,0.26), colors[i%4])
		b.material_override.roughness = 0.25
		b.material_override.metallic = 0.1
		var cord := Art.box(root, Vector3(0,-1.0,0), Vector3(0.015,1.6,0.015), Color.WHITE)
		cord.material_override = string_mat
		root.set_meta("phase", i*0.9)
		root.set_meta("base", root.position.y)
		bobbers.append(root)

func confetti():
	var bits := CPUParticles3D.new()
	add_child(bits)
	bits.position = Vector3(0,8,0)
	bits.amount = particles(140)
	bits.lifetime = 7.0
	bits.preprocess = 7.0
	bits.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	bits.emission_box_extents = Vector3(8,0.5,16)
	bits.direction = Vector3.DOWN
	bits.gravity = Vector3(0,-0.9,0)
	bits.initial_velocity_min = 0.2
	bits.initial_velocity_max = 0.6
	bits.angular_velocity_min = -200
	bits.angular_velocity_max = 200
	bits.scale_amount_min = 0.6
	bits.scale_amount_max = 1.1
	var palette := Gradient.new()
	palette.set_color(0, Color("ff7ad9"))
	palette.set_color(1, Color("54efcc"))
	palette.add_point(0.33, Color("ffd166"))
	palette.add_point(0.66, Color("c48cff"))
	palette.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	bits.color_initial_ramp = palette
	var quad := QuadMesh.new()
	quad.size = Vector2(0.09,0.14)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	quad.material = mat
	bits.mesh = quad

# ---------------------------------------------------------------- power plant

func dress_plant():
	var yard: Node3D = level.get("yard")
	stars(cfg.stars)
	horizon()
	far_skyline(Color("1a1d3d"), Color("7fd0ff"), -46, 0.3)
	clouds(Color("3c3466"), 5, 24, -70)
	glow_up(yard, true)
	glow_up(level, false)
	for node in level.get_children():
		if node is StaticBody3D:
			for part in node.get_children():
				if part is MeshInstance3D and part.material_override is StandardMaterial3D and not part.material_override.emission_enabled:
					textured(part.material_override, 0.35, 0.7)
	# Red warning beacons on the stacks and steam rising from them.
	var steam := []
	for x: float in [-17.0,-11.0,-4.0,4.0,11.0,17.0]:
		var height := 4.5 + absf(x)*0.3
		var top := Vector3(x, height+0.25, -18.9)
		var bulb := Art.oval(self, top, Vector3.ONE*0.16, Color("ff3355"), 0.0, 3.0)
		blinkers.append(bulb.material_override)
		steam.append(top+Vector3.UP*0.2)
	steam_vents(steam, Color(0.85,0.82,1.0,0.18))
	for token in level.get("energy_pickups"):
		lamp(token, Vector3.ZERO, GOLDS[1], 0.8, 2.2)
		sparkle(token, GOLDS[1])
	var secret: Node3D = yard.get("secret")
	if secret:
		lamp(secret, Vector3.ZERO, Color("ef90ff"), 1.1, 2.6)
		sparkle(secret, Color("ef90ff"))
	var lamps: Array = yard.get("lamps")
	if lamps.size() > 0:
		gate_lamp = lamps[0]
		gate_light = lamp(self, Vector3(0,2.2,9.6), Color("ff4969"), 2.2, 6.0)
	var hazard: Node3D = level.get("hazard")
	if hazard:
		lamp(hazard, Vector3(0,0.8,0), Color("ff4969"), 1.4, 3.0)
		chevrons(hazard.position, 1.25)
	plant_yard_props()

# Yellow and black warning stripes framing a hazard pad, flat on the floor.
func chevrons(center: Vector3, half: float):
	var yellow := []
	var black := []
	var i := 0
	for side: int in [-1,1]:
		for k in range(10):
			var t := -half + (k+0.5)*half*0.2
			var list := yellow if (k+i)%2==0 else black
			list.append(spot(Vector3(center.x+t,0.014,center.z+side*half), Vector3(0.25,0.012,0.16), 0.5))
			list.append(spot(Vector3(center.x+side*half,0.014,center.z+t), Vector3(0.16,0.012,0.25), 0.5))
		i += 1
	scatter(box_mesh(), soft(Color("ffc23d"), 0.25), yellow)
	scatter(box_mesh(), soft(Color("141018")), black)

func plant_yard_props():
	# Ground beyond the deck plates, so the yard doesn't end in a void.
	var ground := Art.box(self, Vector3(0,-0.06,0), Vector3(120,0.08,120), Color("141a30"))
	textured(ground.material_override, 0.12, 0.92)
	# Transformer banks outside the fence on both sides.
	var bodies := []
	var fins := []
	var coils := []
	for side: int in [-1,1]:
		for i in range(4):
			var at := Vector3(side*23.5, 1.1, -12.0 + i*7.0)
			bodies.append(spot(at, Vector3(2.4,2.2,3.0)))
			for f in range(6):
				fins.append(spot(at+Vector3(-side*1.28,-0.1,-1.2+f*0.48), Vector3(0.16,1.8,0.08)))
			for c in range(3):
				coils.append(spot(at+Vector3(0,1.55,-0.9+c*0.9), Vector3(0.28,0.9,0.28)))
	var steel := soft(Color("3a4566"))
	steel.metallic = 0.55
	steel.roughness = 0.45
	textured(steel, 0.4, 0.5)
	scatter(box_mesh(), steel, bodies, true)
	scatter(box_mesh(), soft(Color("242a44")), fins)
	var glass := CylinderMesh.new()
	glass.top_radius = 0.35
	glass.bottom_radius = 0.5
	glass.height = 1.0
	glass.radial_segments = 10
	scatter(glass, soft(Color("63e8ff"), 1.4), coils)
	# Cooling towers on the horizon with slow steam.
	for x: float in [-34.0, 30.0]:
		var tower := CylinderMesh.new()
		tower.top_radius = 4.2
		tower.bottom_radius = 6.0
		tower.height = 16.0
		tower.radial_segments = 24
		var t := Art.shape(self, tower, Vector3(x,7.5,-38), Color("2b2f52"))
		textured(t.material_override, 0.15, 0.9)
		Art.cylinder(self, Vector3(x,15.6,-38), 4.3, 0.4, Color("ff4969")).material_override = soft(Color("ff4969"), 0.8)
	steam_vents([Vector3(-34,16,-38), Vector3(30,16,-38)], Color(0.8,0.78,0.95,0.12))
	# Light pools from tall yard lamps beyond the fence.
	var pools := []
	var heads := []
	for side: int in [-1,1]:
		for z: float in [-14.0, -2.0, 10.0]:
			heads.append(spot(Vector3(side*20.6,6.2,z), Vector3(0.9,0.18,0.5)))
			pools.append(spot(Vector3(side*20.2,-0.015,z), Vector3(4.0,0.01,4.0)))
	scatter(box_mesh(), soft(Color("ffd9a0"), 2.2), heads)
	var posts := []
	for side: int in [-1,1]:
		for z: float in [-14.0, -2.0, 10.0]:
			posts.append(spot(Vector3(side*21.0,3.1,z), Vector3(0.18,6.2,0.18)))
	scatter(box_mesh(), soft(Color("1c2238")), posts)
	var pool_mat := soft(Color("ffcf7a"))
	pool_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pool_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pool_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	pool_mat.albedo_color = Color(1.0,0.75,0.45,0.2)
	pool_mat.albedo_texture = puff_texture()
	var disc := PlaneMesh.new()
	disc.size = Vector2.ONE
	scatter(disc, pool_mat, pools)

# ---------------------------------------------------------------- motion

func _process(dt: float):
	if not ready_done: return
	clock += dt
	for mat in follow:
		var want: Color = mat.albedo_color
		if tints.has(mat):
			var t: Color = tints[mat]
			want = Color(want.r*t.r, want.g*t.g, want.b*t.b)
		if mat.emission != want: mat.emission = want
	var throb := 1.0 + 1.1*(0.5+0.5*sin(clock*6.0))
	for mat in pulses:
		mat.emission_energy_multiplier = throb if near(mat.albedo_color, DANGER) else TRIM
	if gate_light and is_instance_valid(gate_lamp):
		var c: Color = (gate_lamp.material_override as StandardMaterial3D).albedo_color
		gate_light.light_color = c
	for pair in hazard_lights:
		var l: OmniLight3D = pair[0]
		var m: MeshInstance3D = pair[1]
		var c: Color = (m.material_override as StandardMaterial3D).albedo_color
		l.light_color = c
		l.light_energy = 2.2 if near(c, DANGER) else 0.8
	for mat in blinkers:
		mat.emission_energy_multiplier = 4.0 if fmod(clock, 1.6) < 0.25 else 0.3
	for rig in sweeps:
		var ph: float = rig.get_meta("phase")
		var side: float = rig.get_meta("side")
		rig.rotation = Vector3(-0.75 + 0.18*sin(clock*0.9+ph), -side*PI/2 + 0.5*sin(clock*0.6+ph), 0)
	for d in drifters:
		d.position.x = sin(clock*0.015)*25.0
	for i in range(chase.size()):
		chase[i].emission_energy_multiplier = 2.2 + 1.4*(0.5+0.5*sin(clock*3.0 - i*1.6))
	for f in flicker:
		var lit := not (fmod(clock, 5.3) > 4.6 and fmod(clock*17.0, 1.0) > 0.45)
		var sign: Label3D = f[0]
		var frame: StandardMaterial3D = f[1]
		var full: Color = f[2]
		sign.modulate = full if lit else full*Color(0.25,0.25,0.25,1)
		frame.emission_energy_multiplier = 2.6 if lit else 0.3
	if rockets.size() > 0:
		rocket_clock -= dt
		if rocket_clock <= 0:
			rocket_clock = 1.3 + 0.9*absf(sin(clock*1.7))
			var r := rockets[rocket_next % rockets.size()]
			rocket_next += 1
			var ahead := 0.0
			if theme.begins_with("run") and is_instance_valid(level.get("hero")): ahead = level.hero.position.z - 14.0
			r.position = Vector3(sin(clock*2.3)*18.0, 21.0 + 4.0*absf(cos(clock*1.1)), ahead - 30.0 - 6.0*absf(sin(clock*0.7)))
			r.restart()
	for b in bobbers:
		var ph: float = b.get_meta("phase")
		b.position.y = float(b.get_meta("base")) + 0.18*sin(clock*1.3+ph)
		b.rotation.z = 0.12*sin(clock*0.9+ph)
	for i in range(birds.size()):
		var bird := birds[i]
		if bird.has_meta("drift"):
			bird.position.x += dt*0.35
			bird.position.y = 17.0 + 0.6*sin(clock*0.3)
			continue
		bird.position.x += dt*(2.2+0.3*i)
		if bird.position.x > 45: bird.position.x = -45
		var flap := 0.5*sin(clock*9.0+i)
		bird.get_node("Wing0").rotation.z = flap
		bird.get_node("Wing2").rotation.z = -flap
	if theme != "plant":
		var city: Node3D = level.get("city")
		if city.get_child_count() != city_count:
			city_count = city.get_child_count()
			for body in city.get_children():
				if body is StaticBody3D and not dressed.has(body):
					dressed[body] = true
					dress_deck(body)
			glow_up(city, true)
