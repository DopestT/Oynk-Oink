extends Node3D

const Art = preload("res://game/art.gd")
const Progress = preload("res://game/progress.gd")
const SPAWN: = Vector3(-6.0, 0.6, 0.0)
const BALL_START: = Vector3(-3.8, 0.36, 0.0)
const CORE_SPOT: = Vector3(6.4, 0.75, 0.0)
const DOMINO_COUNT: = 7
const TEAL: = Color("#60decb")
const GOLD: = Color("#ffc26b")

var player: CharacterBody3D
var pig: Node3D
var hooves: Array[MeshInstance3D] = []
var ball: RigidBody3D
var dominoes: Array[RigidBody3D] = []
var toppled: Array[bool] = []
var core: MeshInstance3D
var gate: Node3D
var gear: MeshInstance3D
var camera: Camera3D
var hud: VBoxContainer
var status: Label
var score: Label
var kick_button: Button
var actions: HBoxContainer
var next_button: Button
var touch_goal: = Vector3.ZERO
var has_goal: = false
var elapsed: = 0.0
var kicks: = 0
var unlocked: = false
var complete: = false
var reset_queued: = false
var ball_return: = 0.0
var return_pending: = false
var progress: = Progress.new()
var walk_clock: = 0.0
var steam: Array[MeshInstance3D] = []
var cups: Array[MeshInstance3D] = []
var cups_scored: Array[bool] = []
var sfx: AudioStreamPlayer
var sounds: Array[AudioStreamWAV] = []

func _ready() -> void :
	setup_input()
	make_room()
	make_ui()
	make_audio()
	if not "--test" in OS.get_cmdline_user_args():
		progress.load_progress()
	restart()

func setup_input() -> void :
	var binds: = {"left": [KEY_A, KEY_LEFT], "right": [KEY_D, KEY_RIGHT], "up": [KEY_W, KEY_UP], "down": [KEY_S, KEY_DOWN], "kick": [KEY_SPACE], "restart": [KEY_R]}
	for action in binds:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for key in binds[action]:
			var event: = InputEventKey.new()
			event.physical_keycode = key
			if not InputMap.action_has_event(action, event):
				InputMap.action_add_event(action, event)

func make_room() -> void :
	make_lighting()
	static_box(Vector3(0, -0.3, 0), Vector3(16, 0.6, 9), Color("#89597b"))
	for z in [-4.48, 4.48]:
		static_box(Vector3(0, 0.21, z), Vector3(16, 0.43, 0.23), Color("#3d3559"))
	for x in [-7.95, 7.95]:
		static_box(Vector3(x, 0.21, 0), Vector3(0.22, 0.43, 9), Color("#3d3559"))
	make_room_decor()
	gate = Node3D.new()
	add_child(gate)
	gate.position = Vector3(5.55, 0, 0)
	for z in [ - 0.84, 0.84]:
		Art.box(self, Vector3(5.55, 0.8, z), Vector3(0.3, 1.6, 0.28), Color("#b48369"), 0.45)
	for i in range(5):
		Art.box(gate, Vector3(0, 0.7, - 0.65 + i * 0.325), Vector3(0.18, 1.38, 0.14), GOLD, 0.35)
	Art.cylinder(self, Vector3(CORE_SPOT.x, 0.095, 0), 0.67, 0.2, Color("#313047"))
	gear = Art.cylinder(self, Vector3(6.75, 1.54, -2.8), 0.51, 0.18, Color("#bc8c68"))
	for i in range(12):
		var radial: = Vector3(cos(i * TAU / 12), 0, sin(i * TAU / 12))
		var tooth: = Art.box(gear, radial * 0.51, Vector3(0.18, 0.16, 0.18), GOLD)
		tooth.rotation.y = - i * TAU / 12
	core = Art.oval(self, CORE_SPOT, Vector3(0.55, 0.78, 0.55), GOLD, 0.32, 0.8)
	make_player()

	for i in range(3):
		cups.append(Art.cylinder(self, Vector3(i * 1.45 - 1.2, 0.19, 2.45), 0.2, 0.38, TEAL))
		cups_scored.append(false)

func make_room_decor() -> void :
	for x in range(-7, 8):
		for z in range(-4, 5):
			Art.box(self, Vector3(x, -0.01, z), Vector3(0.985, 0.025, 0.985), Color("#b16f83") if (x + z) % 2 == 0 else Color("#a36479"))
	Art.box(self, Vector3(0, 0.025, 0), Vector3(15, 0.04, 1.5), Color("#423858"))
	for x in range(-7, 8):
		for z in [-0.79, 0.79]:
			Art.box(self, Vector3(x, 0.04, z), Vector3(0.75, 0.03, 0.035), GOLD)
	for i in range(5):
		var x: = -6.0 + i * 3.0
		Art.cylinder(self, Vector3(x, 0.72, -3.55), 0.46, 1.38, Color("#73405d"))
		Art.cylinder(self, Vector3(x, 1.41, -3.55), 0.52, 0.14, GOLD)
		Art.cylinder(self, Vector3(x, 0.34, -3.55), 0.48, 0.09, GOLD)
		Art.oval(self, Vector3(x, 1.49, -3.55), Vector3(0.23, 0.12, 0.23), Color("#542f49"))
	Art.box(self, Vector3(0, 1.95, -3.72), Vector3(13, 0.18, 0.2), Color("#a85b67"), 0.3)
	for x in [-6, 0, 6]:
		var bulb: = OmniLight3D.new()
		bulb.light_color = GOLD
		bulb.light_energy = 1.4
		bulb.omni_range = 5.2
		add_child(bulb)
		bulb.position = Vector3(x, 2.3, -2.7)
	for i in range(12):
		var x: = -6.0 + (i % 5) * 3.0
		steam.append(Art.oval(self, Vector3(x, 1.6, -3.55), Vector3(0.2, 0.2, 0.2), Color("#e6b0ae"), 0.0, 0.1))

func make_lighting() -> void :
	camera = Camera3D.new()
	add_child(camera)
	camera.position = Vector3(0, 15, 15)
	camera.look_at(Vector3(0, 0, 0))
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 19.8
	camera.current = true
	var env: = WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("#182237")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("#c5d6ff")
	env.environment.ambient_light_energy = 0.63
	add_child(env)
	var light: = DirectionalLight3D.new()
	add_child(light)
	light.rotation_degrees = Vector3(-52, -28, 0)
	light.light_color = Color("#ffe4c5")
	light.light_energy = 1.18
	light.shadow_enabled = true

func make_audio() -> void :
	sfx = AudioStreamPlayer.new()
	sfx.volume_db = -10.0
	add_child(sfx)
	sounds.append(tone(170.0, 0.09, 0.4))
	sounds.append(tone(420.0, 0.12, 1.25))
	sounds.append(tone(660.0, 0.37, 1.5))

func tone(frequency: float, length: float, harmonics: float) -> AudioStreamWAV:
	var wav: = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 22050
	var samples: = PackedByteArray()
	var count: = int(length * 22050.0)
	samples.resize(count * 2)
	for i in range(count):
		var t: = float(i) / 22050.0
		var envelope: = minf(t / 0.006, 1.0) * pow(1.0 - t / length, 2)
		var wave: = sin(TAU * frequency * t) + sin(TAU * frequency * harmonics * t) * 0.35
		samples.encode_s16(i * 2, int(12000 * envelope * wave))
	wav.data = samples
	return wav

func play_sound(index: int) -> void :
	sfx.stream = sounds[index]
	sfx.play()

func collider(body: CollisionObject3D, shape: Shape3D, spot: = Vector3.ZERO) -> void :
	var shape_node: = CollisionShape3D.new()
	shape_node.shape = shape
	body.add_child(shape_node)
	shape_node.position = spot

func static_box(spot: Vector3, size: Vector3, tint: Color) -> void :
	var body: = StaticBody3D.new()
	add_child(body)
	body.position = spot
	var hull: = BoxShape3D.new()
	hull.size = size
	collider(body, hull)
	Art.box(body, Vector3.ZERO, size, tint)

func make_player() -> void :
	player = CharacterBody3D.new()
	player.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	player.collision_layer = 2
	player.collision_mask = 1
	add_child(player)
	var sphere: = SphereShape3D.new()
	sphere.radius = 0.41
	collider(player, sphere)
	pig = Node3D.new()
	player.add_child(pig)
	var pink: = Color("#f18da8")
	Art.oval(pig, Vector3(0, - 0.05, - 0.12), Vector3(1.05, 0.88, 1.25), pink)
	Art.oval(pig, Vector3(0, 0.15, 0.39), Vector3(0.95, 0.85, 0.83), Color("#ffabc0"))
	Art.oval(pig, Vector3(0, 0.05, 0.77), Vector3(0.56, 0.34, 0.27), Color("#d76182"))
	for side in [-1, 1]:
		var ear: = Art.oval(pig, Vector3(0.35 * side, 0.58, 0.31), ear_size(side), pink)
		ear.rotation.z = - 0.3 * side
		Art.oval(pig, Vector3(0.12 * side, 0.06, 0.9), Vector3(0.082, 0.105, 0.04), Color("#7b405b"))
		Art.oval(pig, Vector3(0.26 * side, 0.27, 0.74), Vector3(0.1, 0.13, 0.063), Color("#322744"))
		for forward in [-1, 1]:
			hooves.append(Art.oval(pig, Vector3(0.3 * side, - 0.4, 0.32 * forward), Vector3(0.25, 0.34, 0.25), Color("#9b5674")))
	Art.oval(pig, Vector3(0, - 0.02, - 0.76), Vector3(0.2, 0.25, 0.23), pink)
	decorate_player()

func ear_size(side: int) -> Vector3:
	return Vector3(0.33, 0.52, 0.19) if side > 0 else Vector3(0.37, 0.34, 0.2)

func decorate_player() -> void :
	var sash: = Art.box(pig, Vector3(0, 0.27, - 0.28), Vector3(0.23, 0.09, 0.71), Color("#20a6a1"))
	sash.rotation.y = - 0.72
	var clasp: = Art.box(pig, Vector3(0.035, 0.331, - 0.25), Vector3(0.16, 0.055, 0.2), GOLD)
	clasp.rotation.y = - 0.72


func spawn_ball() -> void :
	ball = RigidBody3D.new()
	add_child(ball)
	ball.position = BALL_START
	ball.mass = 1.8
	ball.linear_damp = 0.3
	ball.continuous_cd = true
	ball.collision_layer = 4
	ball.collision_mask = 5
	var sphere: = SphereShape3D.new()
	sphere.radius = 0.35
	collider(ball, sphere)
	Art.oval(ball, Vector3.ZERO, Vector3(0.7, 0.7, 0.7), Color("#60b6f4"), 0.43).name = "BeanShell"
	Art.oval(ball, Vector3(0, 0.3, 0), Vector3(0.32, 0.12, 0.32), Color("#a7e6ff"), 0.25).name = "BeanGlint"

func restart() -> void :
	if is_instance_valid(ball):
		remove_child(ball)
		ball.queue_free()
	for d in dominoes:
		remove_child(d)
		d.queue_free()
	dominoes.clear()
	toppled.clear()
	player.position = SPAWN
	pig.rotation.y = PI / 2
	spawn_ball()
	for i in range(DOMINO_COUNT):
		var d: = RigidBody3D.new()
		add_child(d)
		d.position = Vector3(-1.0 + i * 0.67, 0.552, 0)
		d.mass = 0.28
		d.collision_layer = 4
		d.collision_mask = 5
		d.continuous_cd = true
		var hull: = BoxShape3D.new()
		hull.size = Vector3(0.18, 1.1, 0.74)
		collider(d, hull)
		Art.box(d, Vector3.ZERO, hull.size, Color("#ffdb9b") if i % 2 == 0 else Color("#ef9d82"))
		for y in [ - 0.29, 0.26]:
			Art.oval(d, Vector3(0, y, 0.377), Vector3(0.1, 0.1, 0.018), Color("#673655"))
		dominoes.append(d)
		toppled.append(false)
	unlocked = false
	complete = false
	kicks = 0
	has_goal = false
	ball_return = 0.0
	return_pending = false
	core.visible = false
	for j in range(cups.size()):
		cups_scored[j] = false
		cups[j].visible = true
	gate.position.y = 0
	status.text = "Aim the steel bean into the domino line."
	update_hud()

func make_ui() -> void :
	var layer: = CanvasLayer.new()
	add_child(layer)
	var layout: = Control.new()
	layer.add_child(layout)
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var margin: = MarginContainer.new()
	layout.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 22)
	var v: = VBoxContainer.new()
	hud = v
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(v)
	var title: = Label.new()
	title.text = "OINKOYNK  /  CHAIN REACTION"
	title.add_theme_font_size_override("font_size", 23)
	title.modulate = GOLD
	v.add_child(title)
	score = Label.new()
	score.add_theme_font_size_override("font_size", 25)
	v.add_child(score)
	var space: = Control.new()
	space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(space)
	status = Label.new()
	status.add_theme_font_size_override("font_size", 20)
	v.add_child(status)
	actions = HBoxContainer.new()
	actions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(actions)
	kick_button = Button.new()
	kick_button.text = "Kick  [Space]"
	kick_button.custom_minimum_size = Vector2(132, 54)
	kick_button.focus_mode = Control.FOCUS_NONE
	actions.add_child(kick_button)
	kick_button.pressed.connect(kick)
	var retry: = Button.new()
	retry.text = "Retry  [R]"
	retry.custom_minimum_size = Vector2(132, 54)
	retry.focus_mode = Control.FOCUS_NONE
	actions.add_child(retry)
	retry.pressed.connect( func(): reset_queued = true)
	var hint: = Label.new()
	hint.text = "  Tap floor  /  WASD or arrows"
	actions.add_child(hint)
	add_stage_actions()

func add_stage_actions() -> void :
	next_button = Button.new()
	next_button.text = "Next: Traffic Tangle"
	next_button.focus_mode = Control.FOCUS_NONE
	next_button.custom_minimum_size.y = 54
	next_button.hide()
	actions.add_child(next_button)
	actions.move_child(next_button, 2)
	next_button.pressed.connect(open_traffic)

func open_traffic() -> void :
	if complete or progress.cleared:
		get_tree().change_scene_to_file("res://traffic.tscn")

func _unhandled_input(event: InputEvent) -> void :
	var point: = Vector2.ZERO
	if event is InputEventScreenTouch and event.pressed:
		point = event.position
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		point = event.position
	else:
		return
	if core.visible and camera.unproject_position(core.global_position).distance_to(point) < 32.0:
		touch_goal = Vector3(core.position.x, player.position.y, core.position.z)
		has_goal = true
		return
	var ray: = camera.project_ray_normal(point)
	var origin: = camera.project_ray_origin(point)
	var hit: Variant = Plane(Vector3.UP, 0).intersects_ray(origin, ray)
	if hit is Vector3:
		touch_goal = Vector3(clampf(hit.x, -7.25, 7.25), player.position.y, clampf(hit.z, -4.0, 4.0))
		has_goal = true

func kick() -> void :
	if complete or unlocked:
		return
	var direction: = ball.position - player.position
	direction.y = 0
	if direction.length() > 1.46 or direction.length() < 0.22 or ball.linear_velocity.length() > 1.4:
		status.text = "Stand near the resting bean and kick from the angle you want."
		return
	ball.apply_central_impulse(direction.normalized() * 16.0)
	kicks += 1
	return_pending = true
	ball_return = 0.0
	status.text = "Chain in motion."
	play_sound(0)

func update_hud() -> void :
	var best: = ("  /  BEST %d" % progress.best) if progress.best > 0 else ""
	score.text = "01  COFFEE CATASTROPHE"
	status.tooltip_text = "Optional: roll the bean into the three cups in the side lane."
	score.text += "\n%d/7 DOMINOES   /   %d KICKS   /   %d/3 CUPS%s" % [toppled.count(true), kicks, cups_scored.count(true), best]

	next_button.visible = complete or progress.cleared

func advance_player(delta: float) -> void :
	var axis: = Input.get_vector("left", "right", "up", "down")
	var direction: = Vector3(axis.x, 0, axis.y)
	if direction.length() > 0.01:
		has_goal = false
	elif has_goal:
		var difference: = touch_goal - player.position
		difference.y = 0
		if difference.length() < 0.13:
			has_goal = false
		else:
			direction = difference.normalized()
	player.velocity = direction * 4.9
	player.move_and_slide()
	if direction.length() > 0.05:
		pig.rotation.y = lerp_angle(pig.rotation.y, atan2(direction.x, direction.z), minf(delta * 16, 1))
		walk_clock += delta * 15
	for i in range(hooves.size()):
		var lift: = maxf(0, sin(walk_clock + (i % 2) * PI + (i / 2) * PI)) * 0.16 if direction.length() > 0.05 else 0.0
		hooves[i].position.y = lerpf(hooves[i].position.y, - 0.4 + lift, minf(delta * 16, 1))
	elapsed += delta
	pig.position.y = sin(elapsed * 5) * 0.02

func domino_fell(_position: Vector3, _count: int, _index: int) -> void :
	pass

func _physics_process(delta: float) -> void :
	if reset_queued or Input.is_action_just_pressed("restart"):
		reset_queued = false
		restart()
	advance_player(delta)
	gear.rotate_y(delta * 0.65)
	for i in range(steam.size()):
		var puff_phase: = fposmod(elapsed * 0.55 + float(i) * 0.197, 1.0)
		steam[i].position.x = -6.0 + (i % 5) * 3.0 + sin(puff_phase * TAU) * 0.11
		steam[i].position.y = 1.59 + puff_phase * 0.92
		steam[i].scale = Vector3.ONE * (sin(PI * puff_phase) * 0.23 + 0.01)
	for j in range(cups.size()):
		if not cups_scored[j] and ball.linear_velocity.length() > 0.6 and ball.position.distance_to(cups[j].position) < 0.47:
			cups_scored[j] = true
			cups[j].visible = false
			play_sound(1)
	kick_button.disabled = complete or unlocked
	if Input.is_action_just_pressed("kick"):
		kick()
	for i in range(dominoes.size()):
		if not toppled[i] and dominoes[i].global_transform.basis.y.dot(Vector3.UP) < 0.7:
			toppled[i] = true
			domino_fell(dominoes[i].position, toppled.count(true), i)
	if not unlocked and toppled.count(true) == DOMINO_COUNT:
		unlocked = true
		core.visible = true
		status.text = "All seven fell. Recover the golden core."
		play_sound(1)
	if not unlocked and return_pending and ball.linear_velocity.length() < 0.42:
		ball_return += delta
		if ball_return > 1.8:
			remove_child(ball)
			ball.queue_free()
			spawn_ball()
			return_pending = false
			ball_return = 0.0
			status.text = "Bean returned. Adjust your angle, or retry with R."
	else:
		ball_return = 0.0
	if unlocked:
		gate.position.y = move_toward(gate.position.y, 1.85, delta * 2.7)
		core.position.y = CORE_SPOT.y + sin(elapsed * 4) * 0.13
		core.rotate_y(delta * 2.2)
		if not complete and player.position.distance_to(CORE_SPOT) < 0.58:
			complete = true
			play_sound(2)
			core.visible = false
			var saved: = record_coffee_clear()
			status.text = coffee_finish_text(saved)
	update_hud()


func record_coffee_clear() -> Error:
	return OK if "--test" in OS.get_cmdline_user_args() else progress.record(kicks)

func coffee_finish_text(saved: Error) -> String:
	return "Core recovered. Coffee Catastrophe cleared!" if saved == OK else "Core recovered. Progress could not be saved."
