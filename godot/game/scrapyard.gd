extends "res://game/coffee.gd"

const Show = preload("res://game/show_fx.gd")
const Readout = preload("res://game/shockwave_readout.gd")
const TruffleArt = preload("res://game/truffle_art.gd")
const Motion = preload("res://game/snort_motion.gd")
const PULL_POSE: = [
	[0.0, - 0.1, 0.025, - 0.15, - 0.67, 0.1], 
	[0.11, - 0.31, - 0.065, - 0.34, 0.47, 0.35], 
	[0.24, - 0.16, - 0.033, 0.1, 0.23, 0.28], 
	[0.44, 0.0, 0.0, 0.0, 0.0, 0.0], 
]
const REPEL_POSE: = [
	[0.0, - 0.04, 0.015, - 0.21, 0.14, 0.12], 
	[0.07, 0.31, - 0.083, 0.27, - 0.81, 0.36], 
	[0.18, 0.14, - 0.023, 0.13, - 0.5, 0.24], 
	[0.42, 0.0, 0.0, 0.0, 0.0, 0.0], 
]
const HOME: = Vector3(0, 13, 18)
const LOOK: = Vector3(0, 0.44, - 0.36)
const START: = Vector3(-5.96, 0.6, 0.18)
const PUCK_HOME: = Vector3(-3.8, 0.34, -1.68)
const TURN: = Vector3(1.04, 0, -1.68)
const REPULSE_SPOT: = Vector3(1.04, 0, -3.28)
const PLATE: = Vector3(1.04, 0, 1.48)
const WHEEL_HOME: = Vector3(2.02, 0.47, 2.72)
const LATCH: = Vector3(5.67, 0, 2.72)
const GOAL: = Vector3(6.54, 0.71, - 0.69)
const RANGE: = 5.25
const IRON: = Color("#333449")
const STONE: = Color("#53495b")
const COPPER: = Color("#c88b57")
const RUST: = Color("#78474a")
const YARD_TEAL: = Color("#3b8987")
const CYAN: = Color("#78dbca")
const SAND: = Color("#f1bd78")

var puck: RigidBody3D
var wheel: RigidBody3D
var wheel_model: Node3D
var bar: MeshInstance3D
var yard_gate: StaticBody3D
var gate_hull: CollisionShape3D
var release_lever: Node3D
var plate_deck: MeshInstance3D
var latch_flag: Node3D
var field: = Readout.new()
var fx: = Show.new()
var fixed_view: = false
var performer: Motion
var activations: = 0
var plate_live: = false
var latch_live: = false
var field_clock: = 0.0
var charge_time: = 0.0
var polarity: = 0
var field_point: = Vector3.ZERO
var field_dir: = Vector3.ZERO
var arrow: Node3D
var arrow_meshes: Array[MeshInstance3D] = []
var last_wheel_x: = 0.0

func setup_input() -> void :
	super.setup_input()
	for label in ["magnet_pull", "magnet_repel"]:
		if not InputMap.has_action(label):
			InputMap.add_action(label)
			var ev: = InputEventKey.new()
			ev.physical_keycode = KEY_Q if label == "magnet_pull" else KEY_E
			InputMap.action_add_event(label, ev)

func make_room() -> void :
	make_lighting()
	var env_node: = get_children().filter( func(n): return n is WorldEnvironment)[0] as WorldEnvironment
	env_node.environment.background_color = Color("#181722")
	env_node.environment.ambient_light_color = Color("#c2c9ed")
	env_node.environment.ambient_light_energy = 0.49
	camera.position = HOME
	camera.look_at(LOOK)
	static_box(Vector3(0, - 0.3, 0), Vector3(16, 0.6, 9), IRON)
	for z in [-4.44, 4.44]:
		static_box(Vector3(0, 0.16, z), Vector3(16, 0.32, 0.18), RUST)
	for x in [-7.93, 7.93]:
		static_box(Vector3(x, 0.17, 0), Vector3(0.17, 0.34, 9), RUST)
	Art.box(self, Vector3(0, - 0.5, 0), Vector3(18.1, 0.31, 10.1), Color("#2c2834"))
	for i in range(15):
		for j in range(8):
			Art.box(self, Vector3(-7 + i, 0.016, -3.72 + j * 1.055), Vector3(0.974, 0.034, 1.021), STONE.lightened(0.05 if (i + j) % 2 == 0 else 0.0))
	guide(Vector3(-1.84, 0.13, -2.23), Vector3(5.1, 0.24, 0.11))
	guide(Vector3(-2.12, 0.13, -1.1), Vector3(4.45, 0.24, 0.11))
	guide(Vector3(0.46, 0.13, 0.22), Vector3(0.12, 0.24, 2.6))
	guide(Vector3(1.62, 0.13, - 0.36), Vector3(0.12, 0.24, 3.98))

	guide(Vector3(4.08, 0.13, 2.15), Vector3(4.37, 0.24, 0.1))
	guide(Vector3(4.08, 0.13, 3.29), Vector3(4.37, 0.24, 0.1))
	for i in range(12):
		Art.box(self, Vector3(1.89 + i * 0.365, 0.043, 2.72), Vector3(0.173, 0.02, 1.02), Color("#97735d"))
	Art.box(self, Vector3(-1.42, 0.041, -1.69), Vector3(4.3, 0.021, 0.82), Color("#243945"))
	Art.box(self, Vector3(1.043, 0.041, - 0.04), Vector3(0.87, 0.022, 3.31), Color("#243945"))
	plate_deck = Art.cylinder(self, PLATE + Vector3.UP * 0.075, 0.47, 0.061, Color("#53727b"))
	Art.cylinder(self, PLATE + Vector3.UP * 0.039, 0.57, 0.066, COPPER)
	label_at("PLATE", PLATE + Vector3(0, 0.36, 0.49), SAND, 0.006)
	label_at("LATCH", LATCH + Vector3(0, 0.61, 0.57), SAND, 0.006)
	latch_flag = Node3D.new()
	add_child(latch_flag)
	latch_flag.position = LATCH + Vector3.UP * 0.29
	Art.box(latch_flag, Vector3(0, 0.28, 0), Vector3(0.21, 0.62, 0.78), RUST)
	Art.box(latch_flag, Vector3( - 0.13, 0.31, 0), Vector3(0.075, 0.11, 0.57), SAND)
	release_lever = Node3D.new()
	add_child(release_lever)
	release_lever.position = WHEEL_HOME + Vector3(0.45, 0, 0.01)
	Art.box(release_lever, Vector3(0, 0.39, 0), Vector3(0.148, 0.74, 0.93), COPPER, 0.4)
	for z in [ - 0.44, 0.44]:
		Art.box(self, GOAL + Vector3(-1.28, - 0.18, z), Vector3(0.27, 1.2, 0.21), RUST)
	yard_gate = StaticBody3D.new()
	add_child(yard_gate)
	yard_gate.position = GOAL + Vector3(-1.28, - 0.14, 0)
	var box: = BoxShape3D.new()
	box.size = Vector3(0.24, 1.35, 2.94)
	collider(yard_gate, box)
	gate_hull = yard_gate.get_child(0) as CollisionShape3D
	bar = Art.box(yard_gate, Vector3.ZERO, Vector3(0.23, 0.91, 2.93), COPPER, 0.38)
	Art.cylinder(self, GOAL - Vector3.UP * 0.6, 0.61, 0.24, IRON)
	core = Art.oval(self, GOAL, Vector3(0.46, 0.67, 0.46), SAND, 0.32, 0.84)
	dress_yard()
	make_player()
	add_child(fx)
	add_child(field)
	build_arrow()

func build_arrow() -> void :
	arrow = Node3D.new()
	add_child(arrow)
	for i in range(3):
		for side in [-1, 1]:
			var tick: = Art.box(arrow, Vector3(side * 0.105, 0, 0.34 * float(i)), Vector3(0.069, 0.014, 0.27), CYAN, 0.18)
			tick.rotation.y = side * - 0.78
			arrow_meshes.append(tick)
	arrow.hide()

func show_magnet_direction(delta: float) -> void :
	if fixed_view or plate_live or field_clock <= 0.0:
		arrow.hide()
		return
	var direction: = field_dir
	if polarity > 0:
		direction = field_point - puck.position
		direction.y = 0.0
	if direction.length() < 0.12:
		arrow.hide()
		return
	direction = direction.normalized()
	arrow.position = Vector3(puck.position.x, 0.06, puck.position.z) + direction * 0.57
	arrow.rotation.y = lerp_angle(arrow.rotation.y, atan2(direction.x, direction.z), minf(24 * delta, 1.0)) if arrow.visible else atan2(direction.x, direction.z)
	for part in arrow_meshes:
		var paint: = part.material_override as StandardMaterial3D
		paint.albedo_color = CYAN if polarity > 0 else SAND
	arrow.show()

func guide(at: Vector3, size: Vector3) -> void :
	var b: = StaticBody3D.new()
	b.collision_layer = 8
	b.collision_mask = 0
	add_child(b)
	b.position = at
	var shape: = BoxShape3D.new()
	shape.size = size
	collider(b, shape)
	Art.box(b, Vector3.ZERO, size, COPPER, 0.44)

func dress_yard() -> void :
	Art.box(self, Vector3(0, 0.76, -4.55), Vector3(15.95, 1.51, 0.37), IRON)
	for i in range(7):
		var x: = -6.87 + float(i) * 2.28
		var tint: = [RUST, YARD_TEAL, Color("#62546b")][i % 3] as Color
		Art.box(self, Vector3(x, 0.59, -4.14), Vector3(1.78, 1.12, 0.57), tint, 0.26)
		for rung in range(5):
			Art.box(self, Vector3(x - 0.7 + rung * 0.35, 0.6, -3.826), Vector3(0.043, 0.83, 0.04), COPPER, 0.45)
		Art.box(self, Vector3(x, 1.17, -4.13), Vector3(1.91, 0.16, 0.71), COPPER, 0.4)
		Art.oval(self, Vector3(x, 1.36, -4.04), Vector3(0.132, 0.133, 0.119), SAND, 0.2, 0.63)
	for x in [-2.98, 4.09]:
		Art.box(self, Vector3(x, 1.69, -4.72), Vector3(0.23, 3.39, 0.29), RUST, 0.35)
	Art.box(self, Vector3(0.56, 3.39, -4.72), Vector3(7.3, 0.23, 0.34), COPPER, 0.44)
	for x in [-2.65, -1.5, - 0.35, 0.8, 1.95, 3.1, 4.0]:
		var truss: = Art.box(self, Vector3(x, 3.12, -4.71), Vector3(0.73, 0.084, 0.15), RUST, 0.27)
		truss.rotation.z = 0.69
	for x in [-7.35, -4.91, -2.47, - 0.03, 2.41, 4.87, 7.31]:
		Art.box(self, Vector3(x, - 0.1, 4.56), Vector3(0.135, 0.39, 0.32), RUST)
		Art.oval(self, Vector3(x, 0.12, 4.63), Vector3(0.102, 0.119, 0.081), SAND, 0.2, 0.55)
	label_at("TRUFFLE'S SALVAGE", Vector3(0.56, 2.68, -4.35), SAND, 0.009)

func label_at(value: String, point: Vector3, tint: Color, scale_px: float) -> void :
	var label: = Label3D.new()
	label.text = value
	label.font_size = 56
	label.pixel_size = scale_px
	label.outline_size = 8
	label.modulate = tint
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(label)
	label.position = point

func decorate_player() -> void :
	performer = Motion.new(TruffleArt.build(pig, hooves))

func reset_truffle() -> void :
	performer.reset()

func pose_magnet(direction: int) -> void :
	performer.pose = PULL_POSE if direction > 0 else REPEL_POSE
	performer.pose_time = 0.0

func celebrate_truffle() -> void :
	performer.play("clear")

func advance_truffle(delta: float, travel: float) -> void :
	performer.advance(delta, travel, fixed_view)

func make_audio() -> void :
	super.make_audio()
	sounds.append(tone(128.0, 0.21, 2.08))
	sounds.append(tone(308.0, 0.21, 1.72))

func add_stage_actions() -> void :
	kick_button.text = "Pull  [Q]"
	kick_button.custom_minimum_size.x = 120
	var repel: = Button.new()
	repel.text = "Repel  [E]"
	repel.custom_minimum_size = Vector2(120, 54)
	repel.focus_mode = Control.FOCUS_NONE
	repel.pressed.connect( func(): magnet(-1))
	actions.add_child(repel)
	actions.move_child(repel, 1)
	var back: = Button.new()
	back.text = "Festival Frenzy"
	back.focus_mode = Control.FOCUS_NONE
	back.custom_minimum_size.y = 54
	back.pressed.connect( func(): get_tree().change_scene_to_file("res://festival.tscn"))
	actions.add_child(back)
	actions.move_child(back, 3)
	var motion: = Button.new()
	motion.text = "Motion: on"
	motion.focus_mode = Control.FOCUS_NONE
	motion.custom_minimum_size.y = 54
	motion.pressed.connect( func():
		fixed_view = not fixed_view
		motion.text = "Motion: off" if fixed_view else "Motion: on")
	actions.add_child(motion)
	actions.move_child(motion, 4)
	next_button = Button.new()
	next_button.text = "Next: Underground"
	next_button.focus_mode = Control.FOCUS_NONE
	next_button.custom_minimum_size.y = 54
	next_button.hide()
	actions.add_child(next_button)
	actions.move_child(next_button, 4)
	next_button.pressed.connect(open_underground)

func open_underground() -> void :
	if progress.scrapyard_cleared:
		get_tree().change_scene_to_file("res://underground.tscn")

func mobile_metal(at: Vector3, mass: float, radius: float, mask: int) -> RigidBody3D:
	var d: = RigidBody3D.new()
	d.mass = mass
	d.lock_rotation = true
	d.axis_lock_linear_y = true
	d.gravity_scale = 0.0
	d.linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	d.linear_damp = 0.46
	d.collision_mask = mask
	d.collision_layer = 4
	d.continuous_cd = true
	var mat: = PhysicsMaterial.new()
	mat.friction = 0.09
	mat.bounce = 0.09
	d.physics_material_override = mat
	add_child(d)
	d.position = at
	var hull: = SphereShape3D.new()
	hull.radius = radius
	collider(d, hull)
	return d

func restart() -> void :
	for part in [puck, wheel]:
		if is_instance_valid(part):
			remove_child(part)
			part.queue_free()
	puck = mobile_metal(PUCK_HOME, 1.1, 0.278, 9)
	Art.cylinder(puck, Vector3.ZERO, 0.301, 0.31, IRON)
	Art.cylinder(puck, Vector3.UP * 0.176, 0.291, 0.068, CYAN)
	Art.cylinder(puck, Vector3.UP * 0.22, 0.174, 0.079, IRON)
	for i in range(6):
		var theta: = i * TAU / 6
		Art.box(puck, Vector3(cos(theta) * 0.273, 0.016, sin(theta) * 0.273), Vector3(0.076, 0.3, 0.079), CYAN, 0.28)
	wheel = mobile_metal(WHEEL_HOME, 1.4, 0.424, 9)
	wheel.freeze = true
	wheel_model = Node3D.new()
	wheel.add_child(wheel_model)
	var tire: = TorusMesh.new()
	tire.inner_radius = 0.3
	tire.outer_radius = 0.45
	var tread: = Art.shape(wheel_model, tire, Vector3.ZERO, IRON, 0.08)
	tread.rotation.x = PI * 0.5
	var axle: = Art.cylinder(wheel_model, Vector3.ZERO, 0.31, 0.27, COPPER)
	axle.rotation.x = PI * 0.5
	for i in range(6):
		var angle: = i * TAU / 6
		Art.oval(wheel_model, Vector3(0.231 * cos(angle), 0.231 * sin(angle), 0.147), Vector3(0.043, 0.043, 0.036), IRON, 0.25)
	release_lever.rotation.x = 0.0
	latch_flag.rotation.y = 0.0
	gate_hull.set_deferred("disabled", false)
	bar.position.y = 0.0
	(plate_deck.material_override as StandardMaterial3D).emission_enabled = false
	player.position = START
	player.velocity = Vector3.ZERO
	pig.rotation.y = PI / 2
	has_goal = false
	activations = 0
	plate_live = false
	latch_live = false
	field_clock = 0.0
	charge_time = 0.0
	polarity = 0
	last_wheel_x = WHEEL_HOME.x
	arrow.hide()
	complete = false
	unlocked = false
	core.hide()
	field.reset()
	fx.reset()
	reset_truffle()
	status.text = "Move beside the iron puck. Pull into the bend, then repel toward the plate."
	camera.size = view_size()
	update_hud()

func kick() -> void :
	magnet(1)

func magnet(direction: int) -> void :
	if complete or plate_live or field_clock > 0.0:
		return
	var gap: = player.position - puck.position
	gap.y = 0.0
	if gap.length() > RANGE:
		status.text = "Iron puck is out of reach. Move closer."
		return
	if gap.length() < 0.25:
		status.text = "Step back from the puck to give it a direction."
		return
	pose_magnet(direction)
	var face: = puck.position - player.position
	pig.rotation.y = atan2(face.x, face.z)
	polarity = direction
	field_point = Vector3(player.position.x, PUCK_HOME.y, player.position.z)
	field_dir = gap.normalized() * float(direction)
	charge_time = 1.04 if direction == 1 else 0.29
	field_clock = 0.38
	activations += 1
	puck.sleeping = false
	field.strike(player.position, 1.05, fixed_view)
	if direction < 0:
		puck.linear_velocity = field_dir * 7.2
	status.text = "PULL: iron moves toward Truffle." if direction == 1 else "REPEL: iron moves away from Truffle."
	play_sound(3)

func drive_field(delta: float) -> void :
	if charge_time <= 0.0 or plate_live:
		return
	charge_time -= delta
	if polarity > 0:
		var offset: = field_point - puck.position
		offset.y = 0.0
		if offset.length() <= 0.12:
			puck.linear_velocity = Vector3.ZERO
			charge_time = 0.0
		else:
			puck.linear_velocity = offset.normalized() * minf(8.1, offset.length() * 13.0)
	else:
		puck.apply_central_force(field_dir * 7.5)

func release_wheel() -> void :
	plate_live = true
	puck.linear_velocity = Vector3.ZERO
	puck.freeze = true
	puck.position = PLATE + Vector3.UP * PUCK_HOME.y
	var mat: = plate_deck.material_override as StandardMaterial3D
	mat.emission_enabled = true
	mat.emission = CYAN
	mat.emission_energy_multiplier = 0.7
	wheel.freeze = false
	wheel.linear_velocity = Vector3(6.15, 0, 0)
	status.text = "Plate pressed. Follow the wheel to the latch."
	play_sound(4)

func open_gate() -> void :
	latch_live = true
	unlocked = true
	wheel.linear_velocity = Vector3.ZERO
	wheel.freeze = true
	gate_hull.set_deferred("disabled", true)
	core.show()
	fx.fire(GOAL, 18, 1.74, true)
	status.text = "Wheel hit the latch. Recover the core."
	play_sound(2)

func update_hud() -> void :
	var best: = "  /  BEST %d" % progress.scrapyard_best if progress.scrapyard_best > 0 else ""
	score.text = "06  SCRAPYARD SCRAMBLE\nTRUFFLE   /   %d MAGNET USES%s" % [activations, best]
	next_button.visible = progress.scrapyard_cleared

func view_size() -> float:
	var dims: = get_viewport().get_visible_rect().size
	return maxf(11.65, 20.0 / maxf(0.45, dims.x / maxf(dims.y, 1.0)))

func _physics_process(delta: float) -> void :
	if reset_queued or Input.is_action_just_pressed("restart"):
		reset_queued = false
		restart()
	var before: = player.position
	advance_player(delta)
	field_clock = maxf(0.0, field_clock - delta)
	kick_button.disabled = plate_live or field_clock > 0.0
	if Input.is_action_just_pressed("magnet_pull"):
		magnet(1)
	if Input.is_action_just_pressed("magnet_repel"):
		magnet(-1)
	drive_field(delta)
	if not plate_live and Vector2(puck.position.x, puck.position.z).distance_to(Vector2(PLATE.x, PLATE.z)) < 0.38:
		release_wheel()
	if plate_live:
		release_lever.rotation.x = lerpf(release_lever.rotation.x, -1.42, minf(12 * delta, 1.0))
		wheel_model.rotation.z -= (wheel.position.x - last_wheel_x) / 0.43
		last_wheel_x = wheel.position.x
		if not latch_live and wheel.position.x >= LATCH.x - 0.34 and absf(wheel.position.z - LATCH.z) < 0.4:
			open_gate()
	if latch_live:
		latch_flag.rotation.y = lerpf(latch_flag.rotation.y, -1.26, minf(13 * delta, 1.0))
		bar.position.y = lerpf(bar.position.y, 1.6, minf(11 * delta, 1.0))
		core.rotate_y(delta * 2.2)
		core.position.y = GOAL.y + sin(elapsed * 4.0) * 0.11
		if not complete and player.position.distance_to(GOAL) < 0.58:
			complete = true
			core.hide()
			fx.fire(GOAL, 25, 2.1, true)
			play_sound(2)
			celebrate_truffle()
			var result: = record_scrapyard_clear()
			status.text = scrapyard_clear_text()
			if result != OK:
				status.text += " Progress could not be saved."
	advance_truffle(delta, before.distance_to(player.position))
	show_magnet_direction(delta)
	field.advance(delta, fixed_view)
	fx.tick(delta)
	camera.size = view_size()
	update_hud()

func record_scrapyard_clear() -> Error:
	return progress.record_scrapyard(activations) if not "--test" in OS.get_cmdline_user_args() else OK

func scrapyard_clear_text() -> String:
	return "Expert clear! Two magnet moves." if activations == 2 else "Scrapyard cleared!"
