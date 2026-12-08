extends "res://game/traffic.gd"

const Stage = preload("res://game/traffic_stage.gd")
var street_stage: Node3D
var crossing_state: = -1
const Ledger = preload("res://game/chapter_progress.gd")
const PORT: = Color("#26394e")
const COBBLES: = Color("#677284")
const BRASS: = Color("#c6a565")
const REACH: = 0.99
const CROSS_X: = 0.57
const CROSS_Z: = -1.65
const TRAM_PERIOD: = 6.4
@export var map_number: = 2
var ledger: RefCounted
var points: Array[Vector3] = []
var consoles: Array[Vector3] = []
var desired: Array[bool] = []
var choices: Array[bool] = []
var switches: Array[MeshInstance3D] = []
var switch_marks: Array[Label3D] = []
var track_marks: Array[MeshInstance3D] = []
var root_tram: Node3D
var crossing_plate: MeshInstance3D
var crossing_word: Label3D
var cargo_origin: Vector3
var clear_goal: Vector3
var armed: = false
var failure_time: = 0.0
var route_index: = 0
var failed_attempts: = 0
var tram_blocked: = 0
var step_clock: = 0.0
var may_run: = false
var finished: = false
var write_block: = false
var redirects: = 0
var mastery_suppressed: = false
var master: PanelContainer
var mark_this_run: = false

func responsive_traffic_hud() -> bool:
	return true

func polished_contact() -> bool:
	return true

func _ready() -> void :
	ledger = Ledger.new()
	may_run = ledger.open() == OK and ledger.can_enter("traffic", map_number)
	setup_input()
	make_room()
	make_ui()
	make_audio()
	restart()
	if not may_run:
		if is_instance_valid(master): master.hide()
		status.text = "Finish the previous Traffic map to enter this one."
		kick_button.disabled = true
		redirect_button.disabled = true

func caption(word: String, at: Vector3, scale: = 0.007) -> Label3D:
	var label: = Label3D.new()
	add_child(label)
	label.text = word
	label.font_size = 44
	label.pixel_size = scale
	label.modulate = Color("#f5dfb4")
	label.outline_size = 8
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = at
	return label

func band(a: Vector3, b: Vector3, tint: Color, wide: float) -> void :
	var delta: = b - a
	var shape: = Art.box(self, (a + b) * 0.5 + Vector3.UP * 0.025, Vector3(delta.length(), 0.045, wide), tint)
	shape.rotation.y = atan2( - delta.z, delta.x)

func make_room() -> void :
	if map_number == 2:
		cargo_origin = Vector3(-4.6, 0.36, 0.75)
		points = [Vector3(-2.35, 0, 0.75), Vector3(-2.35, 0, CROSS_Z), Vector3(4.82, 0, CROSS_Z)]
		consoles = [Vector3(-2.92, 0, 2.43), Vector3(-3.65, 0, -1.88)]
		desired = [true, true]
		clear_goal = Vector3(5.32, 0.6, -2.71)
	else:
		cargo_origin = Vector3(-5.11, 0.36, -2.1)
		points = [Vector3(-2.58, 0, -2.1), Vector3(-2.58, 0, 1.92), Vector3(2.55, 0, 1.92), Vector3(2.55, 0, -2.27)]
		consoles = [Vector3(-3.8, 0, - 0.79), Vector3(-1.22, 0, 2.98), Vector3(3.78, 0, 1.27)]
		desired = [true, false, true]
		clear_goal = Vector3(3.85, 0.6, -2.68)
	make_lighting()
	camera.position = Vector3(0, 10.85, 15)
	camera.size = 13.7
	camera.look_at(Vector3.ZERO)
	var env: = get_children().filter( func(n): return n is WorldEnvironment)[0] as WorldEnvironment
	env.environment.background_color = Color("#17273c")
	env.environment.ambient_light_color = Color("#bbcee6")
	env.environment.ambient_light_energy = 0.43
	var key: DirectionalLight3D = get_children().filter( func(n): return n is DirectionalLight3D)[0]
	key.light_energy = 0.88
	street_stage = Stage.new()
	add_child(street_stage)
	street_stage.dress(map_number)
	static_box(Vector3(0, - 0.25, 0), Vector3(14, 0.5, 7.4), COBBLES)
	for x in [-7.03, 7.03]:
		static_box(Vector3(x, 0.22, 0), Vector3(0.12, 0.44, 7.4), PORT)
	for z in [-3.72, 3.72]:
		static_box(Vector3(0, 0.22, z), Vector3(14, 0.44, 0.12), PORT)
	for i in range(11):
		for j in range(6):
			var tint: = COBBLES.lightened(float((i * 3 + j * 5) % 4) * 0.044)
			Art.box(self, Vector3(-6.36 + i * 1.26, 0.017, -3.04 + j * 1.22), Vector3(1.22, 0.04, 1.18), tint)
	var route_start: = Vector3(cargo_origin.x, 0, cargo_origin.z)
	for p in points:
		band(route_start, p, ROAD, 1.35)
		for i in range(1, 5):
			Art.box(self, route_start.lerp(p, float(i) * 0.2) + Vector3.UP * 0.06, Vector3(0.09, 0.024, 0.09), BRASS)
		var track: = Art.cylinder(self, p + Vector3.UP * 0.075, 0.3, 0.12, PORT)
		track_marks.append(track)
		route_start = p
	for i in range(consoles.size()):
		var p: = consoles[i]
		Art.cylinder(self, p + Vector3.UP * 0.258, 0.22, 0.51, PORT)
		switches.append(Art.box(self, p + Vector3.UP * 0.56, Vector3(0.53, 0.13, 0.41), BRASS))
		switch_marks.append(caption("", p + Vector3.UP * 0.85, 0.0058))
		caption(["I", "II", "III"][i], points[i] + Vector3.UP * 0.35, 0.006)
		choices.append(false)
	if map_number == 2:
		band(Vector3(CROSS_X, 0, -3.48), Vector3(CROSS_X, 0, 3.48), Color("#7b5a68"), 1.3)
		for x in [CROSS_X - 0.38, CROSS_X + 0.38]:
			Art.box(self, Vector3(x, 0.093, 0), Vector3(0.052, 0.033, 6.94), Color("#d3a37d"), 0.4)
		root_tram = Node3D.new()
		add_child(root_tram)
		street_stage.install_tram(root_tram, CROSS_X, CROSS_Z)
		for i in range(19):
			Art.box(self, Vector3(CROSS_X, 0.065, -3.45 + i * 0.382), Vector3(0.98, 0.035, 0.078), PORT, 0.3)
		for x in [CROSS_X - 0.7, CROSS_X + 0.7]:
			for j in range(5):
				Art.box(self, Vector3(x, 0.079, CROSS_Z - 0.5 + j * 0.25), Vector3(0.089, 0.037, 0.14), Color("#f1d7a5"))
		crossing_plate = Art.box(self, Vector3(CROSS_X + 0.82, 0.16, CROSS_Z - 0.42), Vector3(0.31, 0.13, 0.31), BRASS)
		crossing_word = caption("CROSSING CLEAR", Vector3(CROSS_X + 1.36, 0.84, CROSS_Z - 0.57))
		caption("DEPOT", Vector3(-4.75, 2.09, -3.46), 0.01)
	else:
		for spot in [Vector3( - 0.04, 0.42, - 0.4), Vector3(4.69, 0.42, - 0.3), Vector3(-5.03, 0.42, 2.58)]:
			Art.box(self, spot, Vector3(2.4, 0.85, 0.86), Color("#6b5a7b"))
			Art.box(self, spot + Vector3.UP * 0.49, Vector3(2.5, 0.15, 0.98), BRASS)
		caption("THREE STREET SWITCH", Vector3(0.6, 2.05, -3.35), 0.009)
		caption("NORTH RECEIVER", points.back() + Vector3.UP * 0.78, 0.0057)
	Art.cylinder(self, clear_goal - Vector3.UP * 0.434, 0.61, 0.33, PORT)
	caption("DISPATCH" if map_number == 2 else "TRAFFIC CORE", clear_goal + Vector3(0, 0.78, - 0.21), 0.0059)
	core = Art.oval(self, clear_goal, Vector3(0.22, 0.31, 0.22), GOLD, 0.27, 0.55)
	if map_number == 2:
		core.mesh = BoxMesh.new()
		(core.mesh as BoxMesh).size = Vector3(0.29, 0.37, 0.16)
		core.scale = Vector3.ONE
	add_child(show_fx)
	make_player()
	setup_contact_effect()
	street_stage.populate_route(map_number)
	street_cast = street_stage.cast

func make_ui() -> void :

	super.make_ui()
	next_button.text = "Next: Three Street Switch" if map_number == 2 else "Next: Loading Bay"
	if map_number == 3:
		master = preload("res://game/expert_route_card.gd").new()
		master.mount(self, [kick_button, redirect_button], ["Kick", "Redirect"], "Loading Bay")

func add_stage_actions() -> void :
	redirect_button = Button.new()
	redirect_button.text = "Redirect [E]"
	redirect_button.focus_mode = Control.FOCUS_NONE
	redirect_button.custom_minimum_size = Vector2(135, 54)
	redirect_button.pressed.connect(toggle_switch)
	actions.add_child(redirect_button)
	actions.move_child(redirect_button, 1)
	next_button = Button.new()
	next_button.focus_mode = Control.FOCUS_NONE
	next_button.custom_minimum_size.y = 54
	next_button.pressed.connect(open_warehouse)
	actions.add_child(next_button)

func spawn_ball() -> void :
	if is_instance_valid(ball):
		remove_child(ball)
		ball.queue_free()
	ball = RigidBody3D.new()
	ball.collision_layer = 4
	ball.collision_mask = 1
	ball.gravity_scale = 0.0
	ball.axis_lock_linear_y = true
	ball.mass = 1.8
	ball.linear_damp = 0.4
	ball.linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	ball.continuous_cd = true
	add_child(ball)
	ball.position = cargo_origin
	var s: = SphereShape3D.new()
	s.radius = 0.34
	collider(ball, s)
	Art.oval(ball, Vector3.ZERO, Vector3.ONE * 0.34, Color("#61abc9"), 0.4)
	Art.oval(ball, Vector3(0, 0.235, 0), Vector3(0.16, 0.066, 0.16), Color("#a0dfe4"), 0.27)

func paint_routes() -> void :
	for i in range(choices.size()):
		switch_marks[i].text = ["I", "II", "III"][i] + "  " + ("B" if choices[i] else "A")
		(switches[i].material_override as StandardMaterial3D).albedo_color = Color("#3a928c") if choices[i] else BRASS
	for i in range(track_marks.size()):
		var paint: = track_marks[i].material_override as StandardMaterial3D
		paint.albedo_color = TEAL if route_index > i else PORT
		paint.emission = TEAL
		paint.emission_enabled = route_index > i

func restart() -> void :
	mark_this_run = false
	clear_staged_contact()
	street_stage.reset_stage()
	crossing_state = -1
	player.position = Vector3(cargo_origin.x - 1.3, 0.6, cargo_origin.z + 0.18)
	pig.rotation.y = 0.83
	penny.reset_pose()
	has_goal = false
	kicks = 0
	unlocked = false
	complete = false
	finished = false
	core.hide()
	choices.fill(false)
	route_index = 0
	armed = false
	failure_time = 0.0
	failed_attempts = 0
	redirects = 0
	mastery_suppressed = false
	tram_blocked = 0
	step_clock = 0.0
	write_block = false
	spawn_ball()
	paint_routes()
	show_fx.reset()
	status.text = "Set both switches to B. Time the tram crossing." if map_number == 2 else "Set I and III to B; keep II on A. Send cargo through all three streets."
	update_hud()

func toggle_switch() -> void :
	if unlocked or complete or armed or failure_time > 0.0 or contact_live:
		return
	var found: = -1
	var best_range: = REACH
	for i in range(consoles.size()):
		var d: = Vector2(consoles[i].x - player.position.x, consoles[i].z - player.position.z).length()
		if d < best_range:
			found = i
			best_range = d
	if found < 0:
		status.text = "Walk to a numbered control to redirect."
		return
	choices[found] = not choices[found]
	redirects += 1
	if map_number == 3 and (redirects > 2 or found == 1): mastery_suppressed = true
	var heading: = consoles[found] - player.position
	if Vector2(heading.x, heading.z).length_squared() > 0.01:
		pig.rotation.y = atan2(heading.x, heading.z)
	penny.action(&"Redirect", 0.72)
	paint_routes()
	play_sound(1)
	status.text = "Control %s set to %s." % [["I", "II", "III"][found], "B" if choices[found] else "A"]

func kick() -> void :
	if armed or failure_time > 0.0 or unlocked or complete or contact_live: return
	wind_traffic_kick()

func release_polished_cargo() -> void :
	route_index = 0
	armed = true
	elapsed = 0.0
	kicks += 1
	ball.apply_central_impulse(strike_dir * 16.0)
	street_stage.watch_strike(ball.position)
	street_impact.hit(ball.position - strike_dir * 0.34, strike_dir)
	play_sound(0)
	status.text = "Cargo rolling."

func fail_line(reason: String) -> void :
	failed_attempts += 1
	armed = false
	failure_time = 1.1
	ball.linear_velocity *= 0.1
	street_stage.react_miss(ball.position)
	status.text = reason

func tram_occupies() -> bool:
	return map_number == 2 and absf(root_tram.position.z - CROSS_Z) < 0.98

func _physics_process(delta: float) -> void :
	if not may_run:
		return
	if reset_queued or Input.is_action_just_pressed("restart"):
		reset_queued = false
		restart()
	if complete:
		return
	advance_player(delta)
	step_clock += delta
	if map_number == 2:
		root_tram.position = Vector3(CROSS_X, 0, 2.9 * cos(TAU * step_clock / TRAM_PERIOD))
		var soon: = 2.9 * cos(TAU * (step_clock + 0.36) / TRAM_PERIOD)
		var state: = 2 if tram_occupies() else (1 if absf(soon - CROSS_Z) < 0.98 else 0)
		if state != crossing_state:
			crossing_state = state
			var sign_mat: = crossing_plate.material_override as StandardMaterial3D
			crossing_word.text = ["CROSSING CLEAR", "TRAM APPROACHING", "TRAM CROSSING · HOLD"][state]
			sign_mat.albedo_color = [Stage.CLEAR, Stage.AMBER_WAIT, Stage.HOLD][state]
			sign_mat.emission = sign_mat.albedo_color
			sign_mat.emission_enabled = true
			sign_mat.emission_energy_multiplier = 0.28
		street_stage.show_crossing(root_tram.position.z, state, delta)
	kick_button.disabled = armed or failure_time > 0.0 or unlocked or contact_live
	redirect_button.disabled = kick_button.disabled
	if Input.is_action_just_pressed("kick"):
		kick()
	if Input.is_action_just_pressed("redirect"):
		toggle_switch()
	if failure_time > 0.0:
		failure_time = maxf(0.0, failure_time - delta)
		if failure_time <= 0.0:
			spawn_ball()
			route_index = 0
			paint_routes()
			status.text = "Cargo returned to the start. Switch settings stayed put."
	elif armed:
		street_follow(ball.position)
		if map_number == 2 and route_index == 2 and absf(ball.position.x - CROSS_X) < 0.53 and absf(ball.position.z - CROSS_Z) < 0.61 and tram_occupies():
			tram_blocked += 1
			fail_line("The tram occupied the crossing. Try on the green signal.")
		elif route_index < points.size() and Vector2(ball.position.x - points[route_index].x, ball.position.z - points[route_index].z).length() < 0.44 and ball.linear_velocity.length() > 0.58:
			if route_index == points.size() - 1:
				route_index += 1
				armed = false
				unlocked = true
				ball.linear_velocity = Vector3.ZERO
				core.show()
				street_stage.cheer(clear_goal, false)
				show_fx.fire(clear_goal, 12, 1.3)
				status.text = "Cargo docked. Collect the dispatch pass." if map_number == 2 else "All streets connected. Collect the Traffic core."
				play_sound(4)
			elif choices[route_index] != desired[route_index]:
				fail_line("Control %s sends cargo to a closed siding." % ["I", "II", "III"][route_index])
			else:
				var junction: = points[route_index]
				route_index += 1
				var target: = points[route_index] - ball.position
				target.y = 0.0
				var v: = target.normalized() * maxf(5.7, ball.linear_velocity.length())
				ball.apply_central_impulse((v - ball.linear_velocity) * ball.mass)
				show_fx.fire(junction + Vector3.UP * 0.24, 8, 0.94)
				play_sound(3)
				if map_number == 3: status.text = "Street %s cleared. Cargo redirected." % ["I", "II", "III"][route_index - 1]
			paint_routes()
		elif elapsed > 5.5 or (elapsed > 0.8 and ball.linear_velocity.length() < 0.43):
			fail_line("Cargo missed the first mark. Adjust your aim.")
	show_fx.tick(delta)
	if unlocked:
		core.rotate_y(delta * 1.9)
		if player.position.distance_to(clear_goal) < 0.59:
			if not write_block:
				var expert: = map_number == 3 and not mastery_suppressed and failed_attempts == 0 and kicks == 1 and redirects == 2
				var saved: Error = ledger.record_route_mastery("traffic") if expert else ledger.record_clear("traffic", map_number)
				if saved == OK:
					mark_this_run = expert
					finished = true
					complete = true
					core.hide()
					penny.action(&"Celebrate", 1.08)
					street_stage.cheer(clear_goal, true)
					status.text = "Depot saved. The last Traffic map is open." if map_number == 2 else ("Traffic core and Switchcraft saved." if expert else "Traffic core saved. All three maps clear.")
				else:
					write_block = true
					status.text = "Pickup reached but the checkpoint did not save. Step away and retry."
		else:
			write_block = false
	var dims: = get_viewport().get_visible_rect().size
	camera.size = maxf(11.2, 15.72 / maxf(0.45, dims.x / maxf(dims.y, 1.0)))
	update_hud()

func open_warehouse() -> void :
	if not finished:
		return
	if map_number == 2 and ledger.can_enter("traffic", 3):
		get_tree().change_scene_to_file("res://three_street_switch.tscn")
	elif map_number == 3 and ledger.can_enter("warehouse", 1):
		get_tree().change_scene_to_file("res://loading_bay.tscn")

func update_hud() -> void :
	if map_number == 3:
		var phase: = "DOCKED" if unlocked else "%d/3 STREETS" % mini(3, route_index)
		var signals: = "I: %s  ·  II: %s  ·  III: %s" % ["B" if choices[0] else "A", "B" if choices[1] else "A", "B" if choices[2] else "A"]
		score.text = ("02 · TRAFFIC / 3 OF 3\nTHREE STREET SWITCH\n%s · %s" if traffic_hud_narrow else "02 · TRAFFIC  /  3 OF 3\nTHREE STREET SWITCH  ·  %s\n%s") % [phase, signals]
	else:
		score.text = ("02 · TRAFFIC / 2 OF 3\nTRAM DEPOT\n%d/%d MARKS · %d KICKS" if traffic_hud_narrow else "02 · TRAFFIC  /  2 OF 3\nTRAM DEPOT  ·  %d/%d MARKS  ·  %d KICKS") % [route_index, points.size(), kicks]
	next_button.visible = finished
	if map_number == 3:
		var open_rule: = "Flip I and III once. Dock on the first kick."
		var lost: = "Extra redirect used." if mastery_suppressed else ("Cargo returned." if failed_attempts > 0 else "")
		var meter: = "%d/2 switches · %d/3 streets" % [int(choices[0]) + int(choices[2]), mini(3, route_index)]
		master.refresh("Switchcraft", open_rule, meter, lost, unlocked, finished, ledger.switchcraft, mark_this_run)
