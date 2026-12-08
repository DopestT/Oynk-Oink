extends Node3D

const Art = preload("res://game/art.gd")
const Boot = preload("res://intro/expanded_boot.gd")
const OynkModel = preload("res://art/Oynk.glb")
const PennyModel = preload("res://art/Penny.glb")
const LENGTH: = 24.0
const ATLAS: = Vector3(0.0, 0.0, -32.0)
const COFFEE: = Vector3(19.0, 0.0, 0.0)
const INK: = Color("#202b42")
const CREAM: = Color("#fae2b7")
const BRASS: = Color("#c38650")
const COPPER: = Color("#915647")
const MINT: = Color("#8ddcce")
const RED: = Color("#dd605d")
const HUES: Array[Color] = [Color("#ffd28b"), Color("#7fded0"), Color("#ed9373"), Color("#80c4ff"), Color("#e397c6"), Color("#eca86f"), Color("#aad889"), Color("#bba4fc")]
const DISTRICTS: = ["COFFEE", "TRAFFIC", "WAREHOUSE", "CYBER", "FESTIVAL", "SCRAPYARD", "UNDERGROUND", "CLOCKWORK"]
const SUBTITLE: = ["PENNY   One push. One predictable result.", "PENNY   Whatever you do, don’t touch the red button.", "OYNK   This one?", "[ The engine releases all eight power cores. ]", "OYNK   One landed by The Daily Grind. I can fix that.", "OYNKOPOLIS NEEDS ITS CORES BACK."]
const TIMES: = Vector3(4.0, 8.0, 14.0)
var elapsed: = 0.0
var max_time: = 0.0
var phase: = -1
var reduced_motion: = false
var handed_off: = false
var launched: = false
var tripped: = false
var impact_fired: = false
var scatter_count: = 0
var fallen: = 0
var landed: = false
var camera: Camera3D
var skip_button: Button
var motion_button: Button
var caption: Label
var subtitle_panel: PanelContainer
var title: Label
var title_panel: VBoxContainer
var room: Node3D
var city: Node3D
var plaza: Node3D
var hero: Node3D
var inventor: Node3D
var hero_anim: AnimationPlayer
var penny_anim: AnimationPlayer
var hero_skel: Skeleton3D
var hero_arm: = -1
const LEFT_PRESS_POINT: = Vector3( - 0.715, 0.566, 0.056)
var press_gap: = 999.0
var active_press_gap: = 999.0
var button_top: MeshInstance3D
var cylinder_rotor: Node3D
var sockets: Array[MeshInstance3D] = []
var burst_cores: Array[MeshInstance3D] = []
var atlas_cores: Array[MeshInstance3D] = []
var atlas_sites: Array[Vector3] = []
var atlas_gates: Array[Label3D] = []
var coffee_core: MeshInstance3D
var bean: RigidBody3D
var dominoes: Array[RigidBody3D] = []
var foley: AudioStreamPlayer
var effects: Array[AudioStreamWAV] = []

func _ready() -> void :
	reduced_motion = Boot.reduced()
	make_world()
	make_workshop()
	make_atlas()
	make_plaza()
	make_ui()
	make_audio()
	present(0.0)

func world_node(at: Vector3) -> Node3D:
	var n: = Node3D.new()
	add_child(n)
	n.position = at
	return n

func make_world() -> void :
	var env: = WorldEnvironment.new()
	add_child(env)
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("#182735")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("#b4cce3")
	env.environment.ambient_light_energy = 0.43
	var key: = DirectionalLight3D.new()
	add_child(key)
	key.rotation_degrees = Vector3(-43, -36, 0)
	key.light_energy = 0.92
	key.light_color = Color("#ffddba")
	key.shadow_enabled = true
	camera = Camera3D.new()
	add_child(camera)
	camera.current = true
	camera.fov = 39.0
	camera.near = 0.07
	camera.far = 145.0

func lamp(at: Vector3, tint: Color, energy: float, radius: float) -> void :
	var light: = OmniLight3D.new()
	add_child(light)
	light.position = at
	light.light_color = tint
	light.light_energy = energy
	light.omni_range = radius
	light.omni_attenuation = 1.22

func chrome(parent: Node3D, at: Vector3, r: float, tint: Color) -> MeshInstance3D:
	var ring: = TorusMesh.new()
	ring.inner_radius = r * 0.76
	ring.outer_radius = r
	ring.rings = 22
	ring.ring_segments = 8
	return Art.shape(parent, ring, at, tint, 0.62)

func rigid(parent: Node3D, at: Vector3, shape: Shape3D, mass: float = 1.0) -> RigidBody3D:
	var n: = RigidBody3D.new()
	parent.add_child(n)
	n.position = at
	n.mass = mass
	n.continuous_cd = true
	var collider: = CollisionShape3D.new()
	collider.shape = shape
	n.add_child(collider)
	return n

func make_workshop() -> void :
	room = world_node(Vector3.ZERO)
	Art.box(room, Vector3(0, - 0.23, 0), Vector3(13, 0.43, 9.0), INK)
	for x in range(-6, 7):
		for z in range(-4, 5):
			Art.box(room, Vector3(x, - 0.006, z), Vector3(0.988, 0.04, 0.986), Color("#7b665d").lightened(0.025 * ((x + z + 42) % 4)))
	Art.box(room, Vector3(0, 2.35, -3.89), Vector3(12.76, 4.87, 0.27), Color("#3d4d5a"))
	for x in [-5.16, -3.01, 2.72, 5.11]:
		var sill: = Vector3(x, 2.47, -3.73)
		Art.box(room, sill, Vector3(1.31, 1.92, 0.055), BRASS, 0.47)
		Art.box(room, sill + Vector3(0, 0, 0.05), Vector3(1.136, 1.73, 0.046), Color("#8ec4d0"), 0.38)
		for runner in [ - 0.33, 0.33]:
			Art.box(room, sill + Vector3(0, runner, 0.088), Vector3(1.16, 0.051, 0.031), INK)
		Art.box(room, sill + Vector3(0, 0, 0.089), Vector3(0.053, 1.78, 0.036), INK)
	for x in [-5.04, -3.91, -2.79, -1.67, 1.77, 2.88, 4.0, 5.12]:
		Art.box(room, Vector3(x, 0.61, -3.28), Vector3(1.02, 1.22, 0.64), Color("#534651"))
		Art.box(room, Vector3(x + 0.24, 0.66, -2.95), Vector3(0.37, 0.066, 0.056), BRASS, 0.42)
		Art.box(room, Vector3(x, 1.25, -3.28), Vector3(1.08, 0.088, 0.71), COPPER, 0.22)
	Art.box(room, Vector3(-1.43, 0.69, 0.04), Vector3(4.56, 0.167, 0.99), Color("#643d42"))
	for x in [-3.56, 0.67]:
		for z in [ - 0.29, 0.39]:
			Art.box(room, Vector3(x, 0.34, z), Vector3(0.14, 0.72, 0.14), INK)
	var table: = StaticBody3D.new()
	room.add_child(table)
	table.position = Vector3(-1.42, 0.762, 0.025)
	var wood: = BoxShape3D.new()
	wood.size = Vector3(4.63, 0.13, 1.01)
	var table_hit: = CollisionShape3D.new()
	table_hit.shape = wood
	table.add_child(table_hit)
	Art.box(table, Vector3.ZERO, wood.size, BRASS, 0.16)
	for i in range(6):
		var tile: = BoxShape3D.new()
		tile.size = Vector3(0.095, 0.55, 0.32)
		var piece: = rigid(room, Vector3(-2.59 + i * 0.212, 1.102, 0.02), tile, 0.077)
		var foot: = PhysicsMaterial.new()
		foot.friction = 1.0
		piece.physics_material_override = foot
		Art.box(piece, Vector3.ZERO, tile.size, HUES[i], 0.28)
		Art.oval(piece, Vector3(0.008, 0.11, 0.153), Vector3(0.021, 0.021, 0.01), INK)
		dominoes.append(piece)
	var b: = SphereShape3D.new()
	b.radius = 0.11
	bean = rigid(room, Vector3(-3.28, 1.168, 0.02), b, 0.07)
	bean.gravity_scale = 0
	bean.axis_lock_linear_y = true
	bean.freeze = true
	Art.oval(bean, Vector3.ZERO, Vector3.ONE * 0.11, Color("#64b5cb"), 0.37)
	var panel: = Vector3(2.22, 0.0, 0.48)
	Art.cylinder(room, panel + Vector3.UP * 0.12, 0.53, 0.24, INK)
	Art.box(room, panel + Vector3.UP * 0.49, Vector3(0.48, 0.86, 0.42), COPPER, 0.44)
	Art.box(room, panel + Vector3.UP * 0.91, Vector3(0.73, 0.147, 0.66), BRASS, 0.46)
	button_top = Art.cylinder(room, panel + Vector3.UP * 1.032, 0.19, 0.12, RED)
	show_text(room, "DO NOT PRESS", panel + Vector3(0, 0.76, 0.346), 42, 0.0048, CREAM)
	cylinder_rotor = world_node(Vector3(0, 1.76, -2.85))
	var outer: = chrome(cylinder_rotor, Vector3.ZERO, 1.24, BRASS)
	outer.rotation.x = PI * 0.5
	var inner: = chrome(cylinder_rotor, Vector3(0, 0, 0.045), 0.85, CREAM)
	inner.rotation.x = PI * 0.5
	for j in range(12):
		var theta: = j * TAU / 12.0
		var bar: = Art.box(cylinder_rotor, Vector3(cos(theta) * 1.13, sin(theta) * 1.13, 0.055), Vector3(0.42, 0.083, 0.16), COPPER, 0.53)
		bar.rotation.z = theta
	for i in range(8):
		var a: = i * TAU / 8.0
		var pos: = Vector3(cos(a) * 0.88, sin(a) * 0.88, 0.15)
		sockets.append(Art.oval(cylinder_rotor, pos, Vector3(0.145, 0.145, 0.145), HUES[i], 0.24, 0.42))
		burst_cores.append(Art.oval(room, Vector3(0, 0, 0), Vector3(0.126, 0.126, 0.126), HUES[i], 0.2, 0.62))
		burst_cores[i].hide()
	Art.box(room, Vector3(0, 2.76, -2.75), Vector3(2.89, 0.28, 0.11), INK)
	show_text(room, "DOMINO ENGINE", Vector3(0, 2.75, -2.65), 53, 0.0055, CREAM)
	inventor = PennyModel.instantiate()
	room.add_child(inventor)
	inventor.position = Vector3(-3.34, 0.018, - 0.61)
	inventor.rotation.y = 0.46
	penny_anim = inventor.find_child("AnimationPlayer", true, false) as AnimationPlayer
	hero = OynkModel.instantiate()
	room.add_child(hero)
	hero.position = Vector3(2.84, 0.016, 0.8)
	hero.rotation.y = -1.01
	hero_anim = hero.find_child("AnimationPlayer", true, false) as AnimationPlayer
	hero_skel = hero.find_child("Skeleton3D", true, false) as Skeleton3D
	hero_arm = hero_skel.find_bone("ArmLeft")
	loop(penny_anim, &"Idle")
	hero_anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	loop(hero_anim, &"Idle")
	lamp(Vector3(-3.52, 2.92, 1.1), Color("#feb979"), 0.61, 6)
	lamp(Vector3(2.75, 3.2, -1.08), Color("#83bce3"), 0.44, 5.1)

func make_atlas() -> void :
	city = world_node(ATLAS)
	Art.box(city, Vector3(0, - 0.25, 0), Vector3(16, 0.48, 12.1), Color("#334451"))
	for z in [-3.95, 0.0, 3.95]:
		Art.box(city, Vector3(0, 0.025, z), Vector3(15.48, 0.052, 1.21), Color("#495c67"))
	for x in [-6.03, -2.0, 2.0, 6.03]:
		Art.box(city, Vector3(x, 0.032, 0), Vector3(0.76, 0.046, 11.1), INK)
	for i in range(8):
		var c: = Vector3(-5.8 + (i % 4) * 3.86, 0, -2.88 + float(floori(i / 4.0)) * 5.72)
		atlas_sites.append(c)
		Art.cylinder(city, c + Vector3.UP * 0.077, 0.88, 0.136, INK)
		for j in range(4):
			var x: = c.x - 0.72 + j * 0.46
			var h: = 0.53 + float(posmod(i * 7 + j * 13, 5)) * 0.27
			var spot: = Vector3(x, h * 0.5, c.z - 0.57)
			var tint: = Color("#52697a").lerp(HUES[i], 0.33)
			Art.box(city, spot, Vector3(0.39, h, 0.79), tint)
			Art.box(city, spot + Vector3.UP * (h * 0.52), Vector3(0.42, 0.071, 0.82), BRASS, 0.28)
			for r in range(1 + floori(h)):
				Art.box(city, Vector3(x, 0.32 + 0.32 * r, c.z - 0.157), Vector3(0.173, 0.109, 0.02), CREAM)
		var sign_n: = show_text(city, DISTRICTS[i], c + Vector3(0, 0.25, 0.78), 44, 0.006, HUES[i])
		sign_n.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		atlas_gates.append(sign_n)
		atlas_cores.append(Art.oval(city, c + Vector3.UP * 3, Vector3(0.145, 0.145, 0.145), HUES[i], 0.26, 0.69))
	lamp(ATLAS + Vector3(-1, 6, 3), Color("#8bbddc"), 0.5, 12)

func make_plaza() -> void :
	plaza = world_node(COFFEE)
	Art.box(plaza, Vector3(0, - 0.19, 0), Vector3(7.2, 0.36, 6.5), Color("#9b7973"))
	for x in range(-3, 4):
		for z in range(-3, 4):
			Art.box(plaza, Vector3(x, 0.002, z), Vector3(0.982, 0.035, 0.982), Color("#a78076").lightened(0.038 * posmod(x * 3 + z, 5)))
	Art.box(plaza, Vector3(0, 1.31, -2.26), Vector3(5.18, 2.62, 0.55), Color("#5d7479"))
	var lintel: = Vector3(0, 2.44, -1.91)
	Art.box(plaza, lintel, Vector3(5.19, 0.33, 0.29), INK)
	show_text(plaza, "THE DAILY GRIND", lintel + Vector3(0, 0, 0.161), 54, 0.0071, CREAM)
	for x in [-1.68, 1.68]:
		Art.box(plaza, Vector3(x, 1.21, -1.971), Vector3(1.35, 1.05, 0.106), BRASS, 0.25)
		Art.box(plaza, Vector3(x, 1.22, -1.902), Vector3(1.15, 0.86, 0.049), Color("#d89758"), 0.23)
		Art.box(plaza, Vector3(x, 1.22, -1.865), Vector3(0.041, 0.915, 0.035), INK)
	for j in range(14):
		Art.box(plaza, Vector3(-2.45 + j * 0.377, 1.907, -1.71), Vector3(0.36, 0.143, 0.41), CREAM if j % 2 == 0 else COPPER)
	Art.box(plaza, Vector3(0, 0.91, -1.93), Vector3(0.88, 1.83, 0.13), INK)
	Art.box(plaza, Vector3(0, 1.22, -1.83), Vector3(0.68, 0.89, 0.031), Color("#8cb7ae"), 0.31)
	coffee_core = Art.oval(plaza, Vector3( - 0.48, 4.6, 0.74), Vector3(0.22, 0.31, 0.22), HUES[0], 0.24, 0.6)
	lamp(COFFEE + Vector3(0, 2.24, 0.06), Color("#ffc47a"), 0.42, 5.5)

func show_text(parent: Node3D, word: String, at: Vector3, px: int, scale_value: float, c: Color) -> Label3D:
	var label: = Label3D.new()
	parent.add_child(label)
	label.position = at
	label.font_size = px
	label.pixel_size = scale_value
	label.outline_size = 8
	label.outline_modulate = INK
	label.modulate = c
	label.text = word
	return label

func loop(player: AnimationPlayer, clip: StringName) -> void :
	player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	player.play(clip)

func make_ui() -> void :
	var layer: = CanvasLayer.new()
	add_child(layer)
	var base: = Control.new()
	layer.add_child(base)
	base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var commands: = HBoxContainer.new()
	base.add_child(commands)
	commands.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	commands.offset_left = -315
	commands.offset_right = -22
	commands.offset_top = 19
	commands.offset_bottom = 68
	commands.alignment = BoxContainer.ALIGNMENT_END
	motion_button = Button.new()
	motion_button.text = "Motion: Low" if reduced_motion else "Motion: On"
	motion_button.custom_minimum_size = Vector2(124, 44)
	commands.add_child(motion_button)
	motion_button.pressed.connect(toggle_motion)
	skip_button = Button.new()
	skip_button.text = "Skip intro"
	skip_button.tooltip_text = "Skip to the game (Esc)"
	skip_button.custom_minimum_size = Vector2(120, 44)
	commands.add_child(skip_button)
	skip_button.pressed.connect(enter_game)
	subtitle_panel = PanelContainer.new()
	subtitle_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	base.add_child(subtitle_panel)
	subtitle_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	subtitle_panel.offset_left = 35
	subtitle_panel.offset_right = -35
	subtitle_panel.offset_top = -111
	subtitle_panel.offset_bottom = -27
	var style: = StyleBoxFlat.new()
	style.bg_color = Color("#142039ed")
	style.border_color = Color("#617088")
	style.set_border_width_all(1)
	style.set_corner_radius_all(12)
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	style.content_margin_left = 18
	style.content_margin_right = 18
	subtitle_panel.add_theme_stylebox_override("panel", style)
	caption = Label.new()
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caption.add_theme_font_size_override("font_size", 27)
	caption.add_theme_color_override("font_color", Color("#fff1d5"))
	subtitle_panel.add_child(caption)
	title_panel = VBoxContainer.new()
	title_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	base.add_child(title_panel)
	title_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title_panel.alignment = BoxContainer.ALIGNMENT_CENTER
	title = Label.new()
	title.text = "OINKOYNK"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 74)
	title.add_theme_constant_override("outline_size", 18)
	title.add_theme_color_override("font_outline_color", INK)
	title.add_theme_color_override("font_color", CREAM)
	title_panel.add_child(title)
	var line: = Label.new()
	line.text = "C H A I N   R E A C T I O N"
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.add_theme_font_size_override("font_size", 23)
	line.add_theme_color_override("font_color", MINT)
	line.add_theme_color_override("font_outline_color", INK)
	line.add_theme_constant_override("outline_size", 10)
	title_panel.add_child(line)
	title_panel.hide()
	get_viewport().size_changed.connect(resize_titles)
	resize_titles()

func resize_titles() -> void :
	var size: = get_viewport().get_visible_rect().size
	var tight: = size.x / maxf(size.y, 1.0) < 1.18
	title.add_theme_font_size_override("font_size", 45 if tight else 74)
	caption.add_theme_font_size_override("font_size", 21 if tight else 27)
	subtitle_panel.offset_left = 15 if tight else 35
	subtitle_panel.offset_right = - (15 if tight else 35)

func toggle_motion() -> void :
	reduced_motion = not reduced_motion
	motion_button.text = "Motion: Low" if reduced_motion else "Motion: On"
	Boot.save_state(false, reduced_motion)

func make_audio() -> void :
	foley = AudioStreamPlayer.new()
	add_child(foley)
	foley.max_polyphony = 3
	foley.volume_db = -9
	effects = [bell(361, 0.13, 20.0), bell(510, 0.09, 60.0), bell(124, 0.36, 12.0), bell(229, 0.43, 9.0), bell(679, 0.28, 14.0), bell(426, 0.46, 7.0)]

func bell(hz: float, duration: float, falloff: float) -> AudioStreamWAV:
	var wave: = AudioStreamWAV.new()
	wave.mix_rate = 22050
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	var octets: = PackedByteArray()
	octets.resize(int(duration * 22050) * 2)
	for i in range(octets.size() / 2):
		var t: = i / 22050.0
		var tone: float = (0.59 * sin(TAU * hz * t) + 0.22 * sin(TAU * hz * 2.13 * t) + 0.16 * sin(TAU * hz * 0.61 * t)) * exp( - t * falloff) * minf(1.0, t * 490.0)
		octets.encode_s16(i * 2, int(tone * 23500))
	wave.data = octets
	return wave

func cue_sound(id: int) -> void :
	foley.stream = effects[id]
	foley.play()

func _physics_process(delta: float) -> void :
	if handed_off: return
	elapsed = minf(LENGTH, elapsed + delta)
	max_time = maxf(max_time, elapsed)
	if elapsed >= 0.68 and not launched and penny_anim.current_animation != &"Redirect":
		penny_anim.play(&"Redirect", 0.07)
	if elapsed >= 1.095 and not launched:
		bean.freeze = false
		bean.apply_central_impulse(Vector3(0.264, 0, 0))
		launched = true
		cue_sound(0)
	if launched and elapsed < 5.5:
		var count: = 0
		for tile in dominoes:
			if tile.global_transform.basis.y.dot(Vector3.UP) < 0.73: count += 1
		if count > fallen:
			fallen = count
			cue_sound(1)
	if elapsed >= 7.44 and tripped and not impact_fired:
		impact_fired = true
		cue_sound(3)
	if elapsed >= 16.22 and not landed:
		landed = true
		cue_sound(4)
	present(elapsed)
	if elapsed >= 7.1 and elapsed < 7.3 and not tripped and active_press_gap < 0.1:
		tripped = true
		press_gap = active_press_gap
		cue_sound(2)
	if elapsed >= LENGTH:
		enter_game()

func frame(at: Vector3, focus: Vector3, lens: float) -> void :
	camera.position = at
	camera.look_at(focus)
	var size: = get_viewport().get_visible_rect().size
	var width: = size.x / maxf(1.0, size.y)
	camera.fov = lens + maxf(0.0, 1.42 - width) * 17.0

func present(t: float) -> void :
	var next: = 0 if t < 4 else (1 if t < 6.52 else (2 if t < 8 else (3 if t < 14 else (4 if t < 19 else 5))))
	if phase != next:
		phase = next
		room.visible = phase <= 2
		cylinder_rotor.visible = phase <= 2
		city.visible = phase == 3
		plaza.visible = phase >= 4
		caption.text = SUBTITLE[phase]
		title_panel.visible = phase == 5
		if phase == 5 and is_instance_valid(foley): cue_sound(5)
	hero.visible = phase >= 1
	var still: = reduced_motion
	var view: = get_viewport().get_visible_rect().size
	var narrow: = view.x / maxf(1.0, view.y) < 0.87
	if phase == 0:
		var u: = 0.0 if still else smoothstep(0, 4, t)
		if narrow:

			frame(Vector3(-3.1, 2.24, 4.55).lerp(Vector3(-3.02, 2.05, 4.19), u), Vector3(-2.55, 1.39, - 0.16), 41.0)
		else:
			frame(Vector3(-4.84, 2.43, 4.49).lerp(Vector3(-4.12, 2.06, 4.19), u), Vector3(-1.66, 1.1, - 0.18), 41.0)
	elif phase <= 2:
		var u: = 0.0 if still else smoothstep(4.0, 8.0, t)
		if narrow:

			frame(Vector3(0.74, 2.29, 4.57).lerp(Vector3(1.03, 2.07, 4.22), u), Vector3(2.34, 1.2, 0.37), 39.0)
		else:
			frame(Vector3( - 0.96, 2.86, 5.05).lerp(Vector3( - 0.44, 2.48, 4.59), u), Vector3(1.3, 1.31, - 0.22), 46.0)
	elif phase == 3:
		var u: = 0.0 if still else smoothstep(8.0, 14.0, t)
		frame(ATLAS + Vector3(-2.0, 15.25, 11.17).lerp(Vector3( - 0.45, 14.62, 10.49), u), ATLAS + Vector3(0, 0.4, 0), 52.0)
	else:
		var u: = 0.0 if still else smoothstep(14.0, 19.5, t)
		frame(COFFEE + Vector3(3.85, 2.49, 7.39).lerp(Vector3(3.01, 2.26, 6.3), u), COFFEE + Vector3(0, 1.33, - 0.38), 41.0)
	var press: = smoothstep(6.65, 7.1, t) * (1.0 - smoothstep(7.3, 7.82, t))
	button_top.position.y = 1.032 - 0.085 * press
	cylinder_rotor.rotation.z = 0.058 * minf(t, 7.44) + 0.25 * sin(smoothstep(7.05, 8.0, t) * PI)
	for i in range(8):
		var a: = float(i) * TAU / 8
		var thrown: = clampf((t - (7.37 + i * 0.035)) / 0.61, 0, 1)
		var active: = tripped and t >= 7.37 + i * 0.035
		sockets[i].visible = not active
		burst_cores[i].visible = active and t < 8.0
		burst_cores[i].position = Vector3(cos(a) * (0.88 + thrown * 2.65), 1.76 + sin(a) * (0.88 + thrown * 1.44) + 0.54 * thrown, -2.69 + thrown * 2.8)
		var flight: = clampf((t - (8.0 + i * 0.19)) / (3.11 + i * 0.16), 0, 1)
		var end: = atlas_sites[i] + Vector3.UP * 0.4
		atlas_cores[i].position = Vector3(0, 5.75, - 0.29).lerp(end, smoothstep(0, 1, flight)) + Vector3.UP * sin(PI * flight) * (1.02 + 0.12 * i)
		atlas_cores[i].visible = t >= 8.0 + i * 0.19
		if active: scatter_count = maxi(scatter_count, i + 1)
	hero.rotation.y = - 0.85 - press * 0.28
	if t > 14.0 and hero.get_parent() != plaza:
		hero.reparent(plaza, false)
		hero.position = Vector3(1.25, 0.024, 1.38)
	elif phase <= 2:
		hero.position = Vector3(2.84 - 0.26 * press, 0.016, 0.8 - 0.27 * press)
	hero_anim.seek(fposmod(t, hero_anim.get_animation(&"Idle").length), true)
	pose_reach(press)
	var fall: = smoothstep(14.42, 16.22, t)
	var bounce: = sin(PI * clampf((t - 16.22) / 0.42, 0.0, 1.0)) * 0.2
	coffee_core.position = Vector3( - 0.66, 0.45 + 4.4 * (1.0 - fall) + bounce, 0.23)
	if not still: coffee_core.rotation.y = t * 1.28
	if hero.get_parent() == plaza: hero.rotation.y = -1.16

func pose_reach(amount: float) -> void :
	if hero_arm < 0 or not is_instance_valid(hero_skel) or amount <= 0.0: return

	hero_skel.force_update_all_bone_transforms()
	var p: = hero_skel.get_bone_global_pose(hero_arm)
	var rest: = hero_skel.get_bone_global_rest(hero_arm)
	var local_tip: = rest.affine_inverse() * LEFT_PRESS_POINT
	var target: = hero_skel.to_local(button_top.global_position + Vector3.UP * 0.061)
	var old_dir: = (p.basis * local_tip).normalized()
	var new_dir: = (target - p.origin).normalized()
	var turn: = Quaternion(old_dir, new_dir)
	var parent: = hero_skel.get_bone_parent(hero_arm)
	var parent_basis: = hero_skel.get_bone_global_pose(parent).basis
	var rotate_local: = (parent_basis.inverse() * Basis(turn) * parent_basis).orthonormalized()
	var neutral: = hero_skel.get_bone_pose_rotation(hero_arm)
	hero_skel.set_bone_pose_rotation(hero_arm, neutral.slerp(rotate_local.get_rotation_quaternion() * neutral, amount))
	hero_skel.force_update_all_bone_transforms()
	var diff: = target - hero_skel.get_bone_global_pose(hero_arm) * local_tip
	hero_skel.set_bone_pose_position(hero_arm, hero_skel.get_bone_pose_position(hero_arm) + parent_basis.inverse() * diff.limit_length(0.085) * amount)
	hero_skel.force_update_all_bone_transforms()
	active_press_gap = hero_skel.to_global(hero_skel.get_bone_global_pose(hero_arm) * local_tip).distance_to(button_top.global_position + Vector3.UP * 0.061)

func _unhandled_key_input(event: InputEvent) -> void :
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		enter_game()

func enter_game() -> void :
	if handed_off: return
	handed_off = true
	Boot.save_state(true, reduced_motion)
	var dest: = Boot.CAMPAIGN
	var replay: = get_node_or_null("/root/StoryReplay")
	if is_instance_valid(replay):
		var prior: String = replay.take_return()
		if not prior.is_empty(): dest = prior
	get_tree().call_deferred("change_scene_to_file", dest)
