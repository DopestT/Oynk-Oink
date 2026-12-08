extends "res://game/coffee.gd"

const ShowFX = preload("res://game/show_fx.gd")
const HOME: = Vector3(0, 15, 15)
const WH_START: = Vector3(-6.25, 0.6, 0)
const WH_BALL: = Vector3(-4.42, 0.36, 0)
const WH_GOAL: = Vector3(6.47, 0.75, 0)
const CRATE_SPOTS: Array[Vector3] = [Vector3(-2.76, 0.52, 0), Vector3(-1.15, 0.52, 0)]
const FLOOR: = Color("#555264")
const COPPER: = Color("#cd8461")
const WOOD: = Color("#916652")

var crates: Array[StaticBody3D] = []
var crate_hits: = 0
var blocked: = 0.0
var did_block: = false
var stamp: = 0.0
var lamp_boxes: Array[MeshInstance3D] = []
var sparks: = ShowFX.new()
var gantry: Node3D
var smash_button: Button
var current_label: = ""
var reduced_motion: = false
var camera_button: Button
var crate_count_after_kick: = -1
var held_fragments: Array[RigidBody3D] = []

func setup_input() -> void :
	super.setup_input()
	if not InputMap.has_action("smash"):
		InputMap.add_action("smash")
		var key: = InputEventKey.new()
		key.physical_keycode = KEY_E
		InputMap.action_add_event("smash", key)

const DistrictSet = preload("res://game/district_set.gd")
var district: Node3D

var warehouse_hud_narrow: = false
var warehouse_more: HFlowContainer
var warehouse_buttons: Dictionary = {}
var warehouse_order: Array[Node] = []

func responsive_warehouse_hud() -> bool:
	return false

func _prepare_warehouse_hud() -> void :
	if not is_instance_valid(actions):
		return
	warehouse_order.assign(actions.get_children())
	for child in warehouse_order:
		if child is Button:
			warehouse_buttons[child] = [child.text, child.custom_minimum_size]
	warehouse_more = HFlowContainer.new()
	warehouse_more.mouse_filter = Control.MOUSE_FILTER_IGNORE
	warehouse_more.add_theme_constant_override("h_separation", 5)
	hud.add_child(warehouse_more)
	get_viewport().size_changed.connect(_fit_warehouse_hud)
	_fit_warehouse_hud()

func _fit_warehouse_hud() -> void :
	var width: = get_viewport().get_visible_rect().size.x
	warehouse_hud_narrow = width < 920.0
	var portrait: = width < 620.0
	var title: = hud.get_child(0) as Label
	title.add_theme_font_size_override("font_size", 15 if warehouse_hud_narrow else 23)
	score.add_theme_font_size_override("font_size", 15 if warehouse_hud_narrow else 25)
	status.add_theme_font_size_override("font_size", 15 if warehouse_hud_narrow else 20)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var index: = 0
	for child in warehouse_order:
		if child is Label:
			child.visible = not warehouse_hud_narrow
		elif child is Button:
			var defaults: Array = warehouse_buttons[child]
			var secondary: bool = child == next_button or child == camera_button
			var destination: Node = warehouse_more if portrait and secondary else actions
			if child.get_parent() != destination:
				child.reparent(destination)
			child.custom_minimum_size = Vector2(74, 46) if warehouse_hud_narrow else defaults[1]
			child.add_theme_font_size_override("font_size", 14 if warehouse_hud_narrow else 16)
			if child == kick_button:
				child.text = "Kick" if warehouse_hud_narrow else defaults[0]
			elif child == smash_button:
				child.text = "Smash" if warehouse_hud_narrow else defaults[0]
			elif str(defaults[0]).begins_with("Retry"):
				child.text = "Retry" if warehouse_hud_narrow else defaults[0]
			elif child == next_button and not child.text.begins_with("Continue"):
				child.text = "Next map" if warehouse_hud_narrow else defaults[0]
		if child.get_parent() == actions:
			actions.move_child(child, index)
			index += 1
	warehouse_more.visible = portrait
	update_hud()

func make_ui() -> void :
	super.make_ui()
	if is_instance_valid(district):
		district.trim_hud(hud, score, status)
	if responsive_warehouse_hud():
		_prepare_warehouse_hud.call_deferred()

func make_room() -> void :
	make_lighting()
	var env: = get_children().filter( func(n): return n is WorldEnvironment)[0] as WorldEnvironment
	env.environment.background_color = Color("#222032")
	env.environment.ambient_light_color = Color("#ded1f8")
	static_box(Vector3(0, - 0.3, 0), Vector3(16, 0.6, 9), FLOOR)
	for x in range(-7, 8):
		for z in [-3, -2, -1, 1, 2, 3]:
			Art.box(self, Vector3(x, 0.012, z), Vector3(0.97, 0.015, 0.96), FLOOR.lightened(0.06 if (x + z) % 2 == 0 else 0.025))
	Art.box(self, Vector3(0, 0.033, 0), Vector3(15.2, 0.04, 1.47), Color("#333649"))
	for x in range(-7, 8):
		for z in [ - 0.84, 0.84]:
			var stripe: = Art.box(self, Vector3(x, 0.062, z), Vector3(0.48, 0.035, 0.1), GOLD)
			stripe.rotation.y = - 0.47
	for z in [-4.45, 4.45]:
		static_box(Vector3(0, 0.21, z), Vector3(16, 0.43, 0.22), Color("#39354e"))
	for x in [-7.93, 7.93]:
		static_box(Vector3(x, 0.21, 0), Vector3(0.24, 0.43, 9), Color("#39354e"))
	for rack in range(4):
		var x: = -5.55 + rack * 3.66
		for end in [-1, 1]:
			Art.box(self, Vector3(x + end * 1.36, 1.42, -3.52), Vector3(0.13, 2.86, 0.68), COPPER, 0.38)
		for level in range(3):
			var y: = 0.22 + level * 0.91
			Art.box(self, Vector3(x, y, -3.52), Vector3(2.82, 0.13, 0.69), Color("#664e67"), 0.28)
			for col in range(3):
				var dye: = [WOOD, COPPER, Color("#5b7f83"), Color("#9f6f83")][(rack + col + level) % 4] as Color
				var load_pos: = Vector3(x + (col - 1) * 0.83, y + 0.31, -3.53)
				Art.box(self, load_pos, Vector3(0.68, 0.49, 0.55), dye)
				Art.box(self, load_pos + Vector3(0, 0.04, 0.289), Vector3(0.22, 0.14, 0.017), Color("#ecd5bc"))
	Art.box(self, Vector3(0, 3.13, -2.75), Vector3(14.8, 0.26, 0.61), Color("#644b70"), 0.24)
	for x in [-6, -2, 2, 6]:
		var fixture: = OmniLight3D.new()
		fixture.light_color = Color("#ffc897")
		fixture.light_energy = 1.16
		fixture.omni_range = 5.8
		add_child(fixture)
		fixture.position = Vector3(x, 2.25, -2.5)
	gantry = Node3D.new()
	add_child(gantry)
	Art.box(gantry, Vector3(0, 3.0, -2.71), Vector3(0.89, 0.31, 0.7), COPPER, 0.36)
	Art.box(gantry, Vector3(0, 2.55, -2.66), Vector3(0.07, 0.83, 0.07), Color("#af9ba8"), 0.52)
	Art.box(gantry, Vector3(0, 2.05, -2.65), Vector3(0.67, 0.29, 0.78), Color("#6aa1a1"), 0.31)
	for i in range(DOMINO_COUNT):
		var lamp: = Art.oval(self, Vector3(i * 0.67, 0.085, -1.2), Vector3(0.27, 0.105, 0.18), Color("#676077"))
		lamp_boxes.append(lamp)
	Art.cylinder(self, WH_GOAL + Vector3(0, - 0.61, 0), 0.57, 0.24, Color("#34304a"))
	core = Art.oval(self, WH_GOAL, Vector3(0.59, 0.85, 0.59), GOLD, 0.28, 0.78)
	add_child(sparks)
	make_player()
	district = DistrictSet.new()
	add_child(district)
	district.warehouse()

func decorate_player() -> void :

	pig.scale = Vector3(1.42, 1.29, 1.18)
	for side in [-1, 1]:
		Art.oval(pig, Vector3(0.36 * side, 0.005, 0.67), Vector3(0.17, 0.31, 0.16), Color("#fff0cf"))
		Art.box(pig, Vector3(0.24 * side, 0.24, - 0.17), Vector3(0.15, 0.1, 0.68), Color("#683b4d"))
		Art.oval(pig, Vector3(0.26 * side, 0.36, 0.69), Vector3(0.14, 0.045, 0.04), Color("#542b3f"))
	for i in range(4):
		var spike: = Art.oval(pig, Vector3(0, 0.61 - float(i) * 0.04, 0.55 - i * 0.21), Vector3(0.16, 0.26, 0.25), Color("#a54744"))
		spike.rotation.x = - 0.3
	Art.box(pig, Vector3(0, 0.315, - 0.19), Vector3(0.27, 0.075, 0.2), COPPER, 0.52)

func ear_size(_side: int) -> Vector3:
	return Vector3(0.39, 0.41, 0.2)

func make_audio() -> void :
	super.make_audio()
	sounds.append(tone(94.0, 0.24, 1.79))
	sounds.append(tone(220.0, 0.23, 0.47))

func add_stage_actions() -> void :
	smash_button = Button.new()
	smash_button.text = "Smash  [E]"
	smash_button.focus_mode = Control.FOCUS_NONE
	smash_button.custom_minimum_size.y = 54
	smash_button.pressed.connect(smash)
	actions.add_child(smash_button)
	actions.move_child(smash_button, 1)
	var back: = Button.new()
	back.text = "Traffic Tangle"
	back.focus_mode = Control.FOCUS_NONE
	back.custom_minimum_size.y = 54
	back.pressed.connect( func(): get_tree().change_scene_to_file("res://traffic.tscn"))
	actions.add_child(back)
	actions.move_child(back, 3)
	camera_button = Button.new()
	camera_button.text = "Camera: on"
	camera_button.focus_mode = Control.FOCUS_NONE
	camera_button.custom_minimum_size.y = 54
	camera_button.pressed.connect( func():
		reduced_motion = not reduced_motion
		camera_button.text = "Camera: off" if reduced_motion else "Camera: on"
		if reduced_motion:
			camera.position = HOME
			camera.size = 19.8
			camera.look_at(Vector3.ZERO))
	actions.add_child(camera_button)
	actions.move_child(camera_button, 4)
	next_button = Button.new()
	next_button.text = "Next: Cyber District"
	next_button.focus_mode = Control.FOCUS_NONE
	next_button.custom_minimum_size.y = 54
	next_button.hide()
	next_button.pressed.connect(open_cyber)
	actions.add_child(next_button)
	actions.move_child(next_button, 3)

func open_cyber() -> void :
	if complete or progress.warehouse_cleared:
		get_tree().change_scene_to_file("res://cyber.tscn")


func remove_body(body: Node3D) -> void :
	if is_instance_valid(body):
		remove_child(body)
		body.queue_free()

func spawn_crate(spot: Vector3) -> void :
	var body: = StaticBody3D.new()
	body.collision_layer = 5
	add_child(body)
	body.position = spot
	var hull: = BoxShape3D.new()
	hull.size = Vector3(0.59, 1.04, 1.06)
	collider(body, hull)
	Art.box(body, Vector3.ZERO, hull.size, WOOD)
	for z in [ - 0.53, 0.53]:
		for y in [ - 0.37, 0, 0.37]:
			Art.box(body, Vector3(0, y, z), Vector3(0.57, 0.055, 0.027), Color("#c08c69"))
	for x in [ - 0.305, 0.305]:
		for z in [ - 0.32, 0.32]:
			Art.box(body, Vector3(x, 0, z), Vector3(0.031, 1.0, 0.14), COPPER)
	district.crate_trim(body)
	crates.append(body)

func restore_ball() -> void :
	remove_body(ball)
	spawn_ball()
	ball.position = WH_BALL
	ball_return = 0.0
	blocked = 0.0

func restart() -> void :
	for c in crates:
		remove_body(c)
	crates.clear()
	for f in held_fragments:
		remove_body(f)
	held_fragments.clear()
	player.position = WH_START
	pig.rotation.y = PI / 2
	pig.scale = Vector3(1.42, 1.29, 1.18)
	has_goal = false
	kicks = 0
	crate_hits = 0
	unlocked = false
	complete = false
	did_block = false
	crate_count_after_kick = -1
	stamp = 0.0
	core.hide()
	sparks.reset()
	restore_ball()
	for spot in CRATE_SPOTS:
		spawn_crate(spot)
	reset_domino_line()
	camera.position = HOME
	camera.size = 19.8
	camera.look_at(Vector3.ZERO)
	status.tooltip_text = ""
	status.text = "Porkchop: clear the cargo lane."
	update_hud()

func reset_domino_line() -> void :
	for d in dominoes:
		remove_body(d)
	dominoes.clear()
	toppled.clear()
	for i in range(DOMINO_COUNT):
		var d: = RigidBody3D.new()
		add_child(d)
		d.position = Vector3(i * 0.67, 0.552, 0)
		d.mass = 0.28
		d.collision_layer = 4
		d.collision_mask = 5
		d.continuous_cd = true
		var h: = BoxShape3D.new()
		h.size = Vector3(0.18, 1.1, 0.74)
		collider(d, h)
		Art.box(d, Vector3.ZERO, h.size, Color("#edb47d") if i % 2 == 0 else Color("#91c2b2"))
		Art.box(d, Vector3(0, 0.02, 0.377), Vector3(0.158, 0.042, 0.02), Color("#654957"))
		dominoes.append(d)
		toppled.append(false)
		paint_lamp(i, false)

func paint_lamp(index: int, on: bool) -> void :
	var m: = lamp_boxes[index].material_override as StandardMaterial3D
	m.albedo_color = GOLD if on else Color("#676077")
	m.emission = GOLD
	m.emission_enabled = on
	m.emission_energy_multiplier = 0.9

func break_planks(spot: Vector3) -> void :
	for i in range(6):
		var f: = RigidBody3D.new()
		f.collision_layer = 0
		f.collision_mask = 1
		f.mass = 0.16
		add_child(f)
		f.position = spot + Vector3(0, float(i % 3) * 0.12, (i - 2.5) * 0.11)
		var hull: = BoxShape3D.new()
		hull.size = Vector3(0.12, 0.14, 0.38)
		collider(f, hull)
		Art.box(f, Vector3.ZERO, hull.size, WOOD.lightened(float(i) * 0.031))
		f.apply_central_impulse(Vector3(cos(i * 2.4) * 0.31, 0.29 + float(i % 3) * 0.07, sin(i * 2.4) * 0.4))
		f.apply_torque_impulse(Vector3(0.04, 0.02, - 0.018) * float(i + 1))
		held_fragments.append(f)

func smash() -> void :
	if unlocked or complete:
		return
	var nearest: = -1
	var reach: = 1.18
	for i in range(crates.size()):
		var c: = crates[i]
		var d: = Vector2(player.position.x - c.position.x, player.position.z - c.position.z).length()
		if d < reach:
			nearest = i
			reach = d
	if nearest < 0:
		status.text = "Get closer to a crate."
		return
	var spot: = crates[nearest].position
	remove_body(crates[nearest])
	crates.remove_at(nearest)
	crate_hits += 1
	break_planks(spot)
	sparks.fire(spot, 21, 2.52, true)
	stamp = 0.35
	play_sound(3)
	status.text = "Cargo lane clear." if crates.is_empty() else "One crate down."

func kick() -> void :
	if blocked > 0:
		return
	var before: = kicks
	super.kick()
	if kicks != before:

		if crates.is_empty() and crate_count_after_kick != 0:
			reset_domino_line()
		crate_count_after_kick = crates.size()
		sparks.fire(ball.position, 7, 1.65)

func update_hud() -> void :
	next_button.visible = complete or progress.warehouse_cleared
	var best: = "   /   BEST %d" % progress.warehouse_best if progress.warehouse_best > 0 else ""
	var next_label: = "03  WAREHOUSE WOBBLE\nPORKCHOP   /   %d/2 CRATES   /   %d/7 DOMINOES   /   %d KICKS%s" % [crate_hits, toppled.count(true), kicks, best]
	if next_label != current_label:
		current_label = next_label
		score.text = current_label

func _physics_process(delta: float) -> void :
	if reset_queued or Input.is_action_just_pressed("restart"):
		reset_queued = false
		restart()
	advance_player(delta)
	gantry.position.x = sin(elapsed * 0.55) * 5.65
	if Input.is_action_just_pressed("smash"):
		smash()
	kick_button.disabled = complete or unlocked or blocked > 0
	smash_button.disabled = complete or unlocked or crates.is_empty()
	if Input.is_action_just_pressed("kick") and not kick_button.disabled:
		kick()
	if not unlocked:
		update_route(delta)
	else:
		core.position.y = WH_GOAL.y + sin(elapsed * 4) * 0.13
		core.rotate_y(delta * 2.2)
		if not complete and player.position.distance_to(WH_GOAL) < 0.61:
			complete = true
			sparks.fire(WH_GOAL, 32, 2.47, true)
			core.hide()
			stamp = 0.65
			play_sound(2)
			var saved: = record_warehouse_clear()
			status.text = warehouse_finish_text(saved)
	update_show(delta)
	update_hud()

func update_route(delta: float) -> void :
	if blocked > 0:
		blocked -= delta
		if blocked <= 0:
			restore_ball()
			status.text = "Cargo returned. Clear the obstruction and try again."
		return
	if kicks > 0 and not crates.is_empty():
		for c in crates:
			if absf(c.position.x - ball.position.x) < 0.72 and absf(c.position.z - ball.position.z) < 0.77:
				blocked = 0.66
				ball.linear_velocity *= 0.19
				did_block = true
				play_sound(4)
				status.text = "Cargo hit a crate."
				return

	if not crates.is_empty() or crate_count_after_kick != 0:
		if kicks > 0 and ball.position.x > -0.48:
			blocked = 0.45
			ball.linear_velocity = Vector3.ZERO
			did_block = true
			return
	else:
		for i in range(dominoes.size()):
			if not toppled[i] and dominoes[i].global_transform.basis.y.dot(Vector3.UP) < 0.7:
				toppled[i] = true
				paint_lamp(i, true)
				sparks.fire(dominoes[i].position, 3, 0.94)
		if toppled.count(true) == DOMINO_COUNT:
			unlocked = true
			core.show()
			sparks.fire(WH_GOAL, 24, 2.1, true)
			stamp = 0.8
			status.text = warehouse_pickup_text()
			play_sound(2)
			return
	if kicks > 0 and ball.linear_velocity.length() < 0.42:
		ball_return += delta
		if ball_return > 1.8:
			restore_ball()
			status.text = "Cargo returned. Adjust your angle."
	else:
		ball_return = 0.0

func update_show(delta: float) -> void :
	sparks.tick(delta)
	stamp = maxf(stamp - delta, 0.0)
	var aim: = Vector3.ZERO
	var zoom: = 15.9 if not reduced_motion else 19.8
	if not reduced_motion:
		if unlocked and stamp > 0:
			aim.x = 1.5
			zoom = 14.9
		elif ball.linear_velocity.length() > 1.9 and not complete:
			aim.x = clampf(ball.position.x * 0.32, -1.45, 1.55)
			zoom = 15.2
		aim.y += sin(stamp * 61) * stamp * 0.12
	camera.position = camera.position.lerp(HOME + aim, minf(delta * 6, 1.0))
	camera.size = lerpf(camera.size, zoom, minf(delta * 6, 1.0))
	camera.look_at(camera.position - HOME)
	pig.scale.y = 1.29 - stamp * 0.24 if not unlocked else 1.29


func record_warehouse_clear() -> Error:
	return progress.record_warehouse(kicks) if not "--test" in OS.get_cmdline_user_args() else OK

func warehouse_finish_text(saved: Error) -> String:
	return "Warehouse cleared!" if saved == OK else "Warehouse cleared. Progress could not be saved."

func warehouse_pickup_text() -> String:
	return "Chain complete. Recover the core."
