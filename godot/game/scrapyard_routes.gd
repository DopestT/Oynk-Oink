extends "res://game/scrapyard.gd"

const Artist = preload("res://game/truffle_actor.gd")
const Ledger = preload("res://game/chapter_progress.gd")
const TITLES: = ["SORTING PEN", "CRANE CROSSING", "BREAKER YARD"]
const PEN_HOME: = Vector3(-4.35, 0.34, 0.36)
const PEN_DOCK: = Vector3(-1.43, 0, 0.36)
const PEN_EXIT: = Vector3(3.48, 0.71, 0.36)
const CROSS_HOME: = Vector3(-5.16, 0.34, -1.79)
const CROSS_TURN: = Vector3(-2.43, 0, -1.79)
const CROSS_DOCK: = Vector3(-2.43, 0, 1.46)
const CROSS_EXIT: = Vector3(4.97, 0.71, 1.45)
@export_range(1, 3) var map_number: = 1
var ledger: RefCounted
var allowed: = false
var pass_saved: = false
var turn_registered: = false
var decoys: Array[MeshInstance3D] = []
var turn_marker: MeshInstance3D
var hoist: Node3D
var crane_carriage: Node3D
var hoist_cable: MeshInstance3D
var crane_signal: MeshInstance3D
var suspended_core: MeshInstance3D
var hoist_clock: = -1.0
var sculpt: Node3D
var pull_guide: Node3D
var repel_guide: Node3D
var compass: Label
var pull_dir: = Vector3.ZERO
var repel_dir: = Vector3.ZERO
var failed_fields: = 0
var precision_clear: = false
var last_compass: = ""
var compact_show: = false
var compact_yard_controls: = false
var retry_touch: Button
var touch_hint: Label
var repel_touch: Button

func _ready() -> void :
	ledger = Ledger.new()
	allowed = ledger.open() == OK and ledger.can_enter("scrapyard", map_number)
	super._ready()
	if not allowed:
		kick_button.disabled = true
		status.text = "Clear the previous map to unlock this yard."

func make_player() -> void :
	player = CharacterBody3D.new()
	player.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	player.collision_layer = 2
	player.collision_mask = 1
	add_child(player)
	var shape: = SphereShape3D.new()
	shape.radius = 0.41
	collider(player, shape)
	pig = Node3D.new()
	player.add_child(pig)
	sculpt = Artist.new()
	pig.add_child(sculpt)
	pull_guide = make_compass_arrow("PULL", CYAN)
	repel_guide = make_compass_arrow("REPEL", SAND)

func reset_truffle() -> void :
	pig.position.y = 0.0
	sculpt.position.y = 0.025 - player.position.y
	sculpt.reset_pose()

func pose_magnet(direction: int) -> void :
	sculpt.action(&"MagPull" if direction > 0 else &"MagRepel", 0.72)

func celebrate_truffle() -> void :
	sculpt.action(&"Celebrate", 1.1)

func advance_truffle(delta: float, travel: float) -> void :
	pig.position.y = 0.0
	sculpt.position.y = 0.025 - player.position.y
	sculpt.step(delta, player.get_real_velocity().length(), travel)

func make_compass_arrow(word: String, c: Color) -> Node3D:
	var stripe: = Node3D.new()
	add_child(stripe)
	var mesh: = Art.box(stripe, Vector3(0, 0.011, - 0.08), Vector3(0.079, 0.025, 0.49), c)
	var mat: = mesh.material_override as StandardMaterial3D
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for side in [-1, 1]:
		var wing: = Art.box(stripe, Vector3(float(side) * 0.107, 0.014, 0.151), Vector3(0.071, 0.029, 0.29), c)
		wing.rotation.y = - side * 0.7
		(wing.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var caption: = Label3D.new()
	stripe.add_child(caption)
	caption.position = Vector3(0, 0.34, 0.24)
	caption.text = word
	caption.font_size = 46
	caption.pixel_size = 0.0053
	caption.outline_size = 8
	caption.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	caption.modulate = c
	stripe.hide()
	return stripe

func make_ui() -> void :
	super.make_ui()
	compass = Label.new()
	hud.add_child(compass)
	hud.move_child(compass, 2)
	compass.add_theme_color_override("font_color", CYAN)
	compass.add_theme_color_override("font_outline_color", IRON)
	compass.add_theme_constant_override("outline_size", 8)
	compass.add_theme_font_size_override("font_size", 17)
	compass.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	compass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in actions.get_children():
		if c is Button and c.text.begins_with("Retry"): retry_touch = c
		if c is Button and c.text.begins_with("Repel"): repel_touch = c
		if c is Label: touch_hint = c
	get_viewport().size_changed.connect(fit_yard_ui)
	fit_yard_ui()

func fit_yard_ui() -> void :
	var dim: = get_viewport().get_visible_rect().size
	compact_show = dim.x < 660 or dim.x / maxf(dim.y, 1.0) < 1.1
	compact_yard_controls = compact_show or dim.x < 920.0
	(hud.get_child(0) as Label).add_theme_font_size_override("font_size", 16 if compact_yard_controls else 23)
	score.add_theme_font_size_override("font_size", 16 if compact_yard_controls else 25)
	status.add_theme_font_size_override("font_size", 15 if compact_yard_controls else 20)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	kick_button.text = "Pull" if compact_yard_controls else "Pull  [Q]"
	kick_button.custom_minimum_size.x = 70 if compact_yard_controls else 120
	repel_touch.text = "Repel" if compact_yard_controls else "Repel  [E]"
	repel_touch.custom_minimum_size.x = 70 if compact_yard_controls else 120
	retry_touch.text = "Retry" if compact_yard_controls else "Retry  [R]"
	retry_touch.custom_minimum_size.x = 64 if compact_yard_controls else 132
	touch_hint.visible = not compact_yard_controls
	for child in actions.get_children():
		if child is Button and child.text.begins_with("Motion"):
			child.text = "Motion" if compact_yard_controls else ("Motion: off" if fixed_view else "Motion: on")

	if not next_button.text.begins_with("Continue"):
		next_button.text = "Next map" if compact_yard_controls else ["Next: Crane Crossing", "Next: Breaker Yard", "Next: First Burrow"][map_number - 1]

func update_compass() -> void :
	if not is_instance_valid(puck) or not is_instance_valid(compass): return
	var actual: = Vector3(player.position.x - puck.position.x, 0, player.position.z - puck.position.z)
	var reach: = actual.length()
	pull_dir = actual.normalized()
	repel_dir = - pull_dir
	var can_aim: = reach >= 0.25 and reach <= RANGE and not plate_live and not complete and charge_time <= 0.0
	pull_guide.visible = can_aim
	repel_guide.visible = can_aim and map_number > 1
	for node in [pull_guide, repel_guide]:
		var direction: = pull_dir if node == pull_guide else repel_dir
		node.position = Vector3(puck.position.x, 0.084, puck.position.z) + direction * 0.84
		node.rotation.y = atan2(direction.x, direction.z)
	var instruction: = ""
	if complete and map_number == 3 and ledger.breaker_precision:
		instruction = "PRECISION MARK SAVED"
	elif plate_live:
		instruction = "PLATE LATCHED · CRANE ROUTE LIVE" if map_number == 3 else "DOCK LATCHED"
	elif reach > RANGE:
		instruction = "OUT OF RANGE · WALK CLOSER"
	elif reach < 0.25:
		instruction = "STEP BACK TO GIVE IRON A DIRECTION"
	elif charge_time > 0.0:
		instruction = "PULL · TOWARD YOU" if polarity > 0 else "REPEL · AWAY FROM YOU"
	elif map_number == 1:
		instruction = "PULL IRON TOWARD YOUR POSITION"
	elif map_number == 2 and turn_registered:
		instruction = "TURN SET · REPEL TOWARD THE DOCK"
	elif map_number == 2:
		instruction = "PULL TO TURN I · REPEL AFTER THE TURN"
	elif activations < 2 and failed_fields == 0:
		instruction = "PRECISION TARGET · TWO CLEAN MOVES"
	else:
		instruction = "PULL TOWARD YOU · REPEL AWAY"
	if instruction != last_compass or compass.text != instruction:
		last_compass = instruction
		compass.text = instruction

func make_room() -> void :
	if map_number == 3:
		super.make_room()
		label_at(TITLES[2], Vector3(-4.05, 2.09, -4.28), SAND, 0.01)
		for x in [3.18, 6.94]:
			Art.box(self, Vector3(x, 2.1, GOAL.z - 0.53), Vector3(0.24, 4.2, 0.25), RUST, 0.28)
		Art.box(self, Vector3(5.06, 4.1, GOAL.z - 0.53), Vector3(4.02, 0.29, 0.3), COPPER, 0.36)
		hoist = Node3D.new()
		add_child(hoist)
		Art.box(hoist, Vector3(0, 0.31, 0), Vector3(0.49, 0.3, 0.48), RUST, 0.28)
		Art.box(hoist, Vector3.ZERO, Vector3(0.055, 0.65, 0.055), IRON, 0.15)
		crane_carriage = Node3D.new()
		add_child(crane_carriage)
		Art.box(crane_carriage, Vector3(0, 0, 0.229), Vector3(0.53, 0.21, 0.78), IRON, 0.43)
		Art.box(crane_carriage, Vector3(0, - 0.11, 0.484), Vector3(0.15, 0.22, 0.15), COPPER, 0.52)
		for x in [ - 0.19, 0.19]:
			var roller: = Art.cylinder(crane_carriage, Vector3(x, 0.087, - 0.02), 0.08, 0.102, COPPER)
			roller.rotation.x = PI * 0.5
		hoist_cable = Art.box(self, Vector3.ZERO, Vector3(0.047, 1.0, 0.049), IRON, 0.56)
		crane_signal = Art.oval(crane_carriage, Vector3(0.23, - 0.019, 0.605), Vector3(0.112, 0.108, 0.089), SAND, 0.39)
		label_at("LIFT", Vector3(6.81, 1.25, GOAL.z - 0.31), SAND, 0.005)
		suspended_core = Art.oval(hoist, Vector3(0, - 0.5, 0), Vector3(0.46, 0.67, 0.46), SAND, 0.32, 0.84)
		return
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
	for x in range(-7, 8):
		for z in range(-4, 5):
			Art.box(self, Vector3(x, 0.011, z), Vector3(0.986, 0.019, 0.984), STONE.lightened(0.04 if (x + z) % 2 == 0 else 0.0))
	dress_yard()
	label_at(TITLES[map_number - 1], Vector3(-4.05, 2.09, -4.28), SAND, 0.01)
	var dock: = dock_point()
	var exit: = exit_point()
	plate_deck = Art.cylinder(self, dock + Vector3.UP * 0.058, 0.52, 0.06, YARD_TEAL)
	Art.cylinder(self, dock + Vector3.UP * 0.036, 0.64, 0.039, IRON)
	label_at("IRON DOCK", dock + Vector3(0, 0.32, 0.63), SAND, 0.0055)
	Art.cylinder(self, exit - Vector3.UP * 0.6, 0.63, 0.24, IRON)
	core = Art.box(self, exit, Vector3(0.37, 0.39, 0.19), SAND, 0.25)
	label_at("YARD PASS", exit + Vector3(0, - 0.19, 0.6), SAND, 0.0055)
	if map_number == 1:
		for x in [-4.4, -3.9, -3.4, -2.9, -2.4, -1.9]:
			Art.box(self, Vector3(x, 0.041, 0.36), Vector3(0.43, 0.026, 0.76), YARD_TEAL)
		for z in [0.36 - 0.51, 0.36 + 0.51]:
			guide(Vector3(-3.05, 0.13, z), Vector3(3.11, 0.24, 0.1))
	else:

		static_box(Vector3(0.31, 0.57, - 0.14), Vector3(3.61, 1.14, 0.88), RUST)
		guide(Vector3(0.31, 0.15, - 0.14), Vector3(3.61, 0.3, 0.88))
		for x in [-1.0, 0.0, 1.0, 1.9]:
			var stripe: = Art.box(self, Vector3(x, 0.74, 0.312), Vector3(0.22, 0.61, 0.045), SAND)
			stripe.rotation.z = 0.47
		for point in [Vector3(-4.19, 0.28, - 0.03), Vector3( - 0.69, 0.28, -1.72), Vector3(0.89, 0.28, 1.53)]:

			decoys.append(Art.cylinder(self, point, 0.36, 0.4, Color("#aa7164")))
			Art.box(self, point + Vector3(0, 0.22, 0), Vector3(0.4, 0.055, 0.09), IRON)
		Art.box(self, Vector3(-3.79, 0.04, -1.79), Vector3(2.8, 0.028, 0.84), YARD_TEAL)
		Art.box(self, Vector3(-2.43, 0.04, - 0.13), Vector3(0.83, 0.028, 3.21), YARD_TEAL)
		guide(Vector3(-1.8, 0.13, 0.04), Vector3(0.1, 0.24, 2.73))
		guide(Vector3(-3.07, 0.13, 0.04), Vector3(0.1, 0.24, 2.73))
		turn_marker = Art.cylinder(self, CROSS_TURN + Vector3.UP * 0.077, 0.48, 0.058, RUST)
		label_at("TURN • I", CROSS_TURN + Vector3(0, 0.39, - 0.55), SAND, 0.0055)
	make_player()
	add_child(fx)
	add_child(field)
	build_arrow()

func dock_point() -> Vector3:
	return PEN_DOCK if map_number == 1 else CROSS_DOCK

func exit_point() -> Vector3:
	return PEN_EXIT if map_number == 1 else CROSS_EXIT

func add_stage_actions() -> void :
	super.add_stage_actions()
	next_button.text = ["Next: Crane Crossing", "Next: Breaker Yard", "Next: First Burrow"][map_number - 1]
	for c in actions.get_children():
		if c is Button and (c.text == "Festival Frenzy" or (map_number == 1 and c.text.begins_with("Repel"))):
			c.hide()

func open_underground() -> void :
	if not pass_saved: return
	if map_number == 1 and ledger.can_enter("scrapyard", 2):
		get_tree().change_scene_to_file("res://crane_crossing.tscn")
	elif map_number == 2 and ledger.can_enter("scrapyard", 3):
		get_tree().change_scene_to_file("res://breaker_yard.tscn")
	elif map_number == 3 and ledger.can_enter("underground", 1):
		get_tree().change_scene_to_file("res://first_burrow.tscn")

func restart() -> void :
	pass_saved = false
	turn_registered = false
	hoist_clock = -1.0
	failed_fields = 0
	precision_clear = false
	last_compass = ""
	if map_number == 3:
		super.restart()
		hoist.position = Vector3(3.2, 3.59, GOAL.z)
		draw_crane()
		set_light(crane_signal, false)
		suspended_core.show()
		status.text = "Pull to the bend, then repel to the plate. Two clean moves earn Precision."
		return
	if is_instance_valid(puck):
		remove_child(puck)
		puck.queue_free()
	puck = mobile_metal(PEN_HOME if map_number == 1 else CROSS_HOME, 1.1, 0.278, 9)
	Art.cylinder(puck, Vector3.ZERO, 0.301, 0.31, IRON)
	Art.cylinder(puck, Vector3.UP * 0.176, 0.291, 0.068, CYAN)
	Art.cylinder(puck, Vector3.UP * 0.22, 0.174, 0.079, IRON)
	player.position = Vector3(-6.31, 0.6, 2.15) if map_number == 1 else Vector3(-6.33, 0.6, - 0.3)
	player.velocity = Vector3.ZERO
	pig.rotation.y = PI / 2
	has_goal = false
	activations = 0
	plate_live = false
	latch_live = false
	field_clock = 0.0
	charge_time = 0.0
	polarity = 0
	arrow.hide()
	complete = false
	unlocked = false
	core.hide()
	field.reset()
	fx.reset()
	reset_truffle()
	set_light(plate_deck, false)
	if is_instance_valid(turn_marker): set_light(turn_marker, false)
	status.text = "Stand on the iron dock and pull the puck to you." if map_number == 1 else "Pull the puck onto TURN I. Then repel it down the side track."
	camera.size = view_size()
	update_hud()

func magnet(direction: int) -> void :
	if not allowed or (map_number == 1 and direction < 0) or complete or plate_live or field_clock > 0.0:
		return
	var before: = activations
	super.magnet(direction)
	if activations == before: failed_fields += 1
	update_compass()

func set_light(part: MeshInstance3D, lit: bool) -> void :
	var material: = part.material_override as StandardMaterial3D
	material.emission = CYAN
	material.emission_energy_multiplier = 0.65
	material.emission_enabled = lit

func planar_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

func draw_crane() -> void :
	crane_carriage.position = Vector3(hoist.position.x, 4.1, GOAL.z - 0.53)
	var cable_top: = 3.98
	var cable_bottom: = hoist.position.y + 0.29
	hoist_cable.scale.y = maxf(0.1, cable_top - cable_bottom)
	hoist_cable.position = Vector3(hoist.position.x, (cable_top + cable_bottom) * 0.5, GOAL.z)

func open_gate() -> void :

	if hoist_clock >= 0.0: return
	hoist_clock = 0.0
	set_light(crane_signal, true)
	wheel.linear_velocity = Vector3.ZERO
	wheel.freeze = true
	precision_clear = activations == 2 and failed_fields == 0
	status.text = "Wheel hit the latch. The crane is lowering the core."
	play_sound(4)

func _physics_process(delta: float) -> void :
	if not allowed: return
	if map_number == 3:
		super._physics_process(delta)
		if hoist_clock >= 0.0 and not latch_live:
			hoist_clock += delta
			var travel: = smoothstep(0.0, 1.0, hoist_clock)
			var drop: = smoothstep(1.0, 1.85, hoist_clock)
			hoist.position = Vector3(lerpf(3.2, GOAL.x, travel), lerpf(3.59, GOAL.y + 0.5, drop), GOAL.z)
			draw_crane()
			if hoist_clock >= 1.85:
				suspended_core.hide()
				super.open_gate()
				if precision_clear: status.text = "Precision ready. Collect the core to save the mark."
		update_compass()
		return
	if reset_queued or Input.is_action_just_pressed("restart"):
		reset_queued = false
		restart()
	var prev: = player.position
	advance_player(delta)
	field_clock = maxf(0.0, field_clock - delta)
	kick_button.disabled = plate_live or field_clock > 0.0
	if Input.is_action_just_pressed("magnet_pull"): magnet(1)
	if Input.is_action_just_pressed("magnet_repel"): magnet(-1)
	drive_field(delta)
	if map_number == 2 and not turn_registered and polarity == 1 and planar_distance(puck.position, CROSS_TURN) < 0.35:
		turn_registered = true
		set_light(turn_marker, true)
		status.text = "TURN I registered. Stand behind the puck and repel it south."
		play_sound(4)
	var dock: = dock_point()
	if not plate_live and planar_distance(puck.position, dock) < 0.38:
		var correct: = polarity == 1 if map_number == 1 else (turn_registered and polarity == -1)
		if correct:
			plate_live = true
			unlocked = true
			puck.linear_velocity = Vector3.ZERO
			puck.freeze = true
			puck.position = dock + Vector3.UP * 0.34
			set_light(plate_deck, true)
			core.show()
			fx.fire(exit_point(), 14, 1.3, true)
			status.text = "Iron dock latched. Collect the yard pass."
			play_sound(4)
		else:
			status.text = "That dock needs the ordered turn and a repelling push."
	if unlocked and not complete:
		var exit: = exit_point()
		core.rotate_y(delta * 2.0)
		core.position.y = exit.y + sin(elapsed * 4) * 0.09
		if player.position.distance_to(exit) < 0.56:
			complete = true
			core.hide()
			var result: = record_scrapyard_clear()
			status.text = scrapyard_clear_text()
			if result != OK: status.text += " Progress could not be saved."
			celebrate_truffle()
			play_sound(2)
	advance_truffle(delta, prev.distance_to(player.position))
	show_magnet_direction(delta)
	field.advance(delta, fixed_view)
	fx.tick(delta)
	camera.size = view_size()
	update_compass()
	update_hud()

func record_scrapyard_clear() -> Error:
	var code: Error = ledger.record_breaker_precision() if map_number == 3 and precision_clear else ledger.record_clear("scrapyard", map_number)
	pass_saved = code == OK
	return code

func scrapyard_clear_text() -> String:
	if map_number == 3: return "Precision earned. Scrapyard core recovered." if precision_clear else "Scrapyard core recovered. All three maps clear."
	return "Yard pass secured. The next track is open."

func update_hud() -> void :
	score.text = "06 · SCRAPYARD  /  %d OF 3\n%s  ·  %d MAGNET USES" % [map_number, TITLES[map_number - 1], activations]
	next_button.visible = pass_saved
	if is_instance_valid(repel_touch):
		kick_button.visible = not compact_yard_controls or not complete
		repel_touch.visible = map_number > 1 and ( not compact_yard_controls or not complete)
