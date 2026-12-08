extends "res://game/coffee_contact.gd"

const Ledger = preload("res://game/chapter_progress.gd")
const START: = Vector3(-4.15, 0.36, 0.05)
const ENTRY: = Vector3(-5.5, 0.6, 1.34)
const LEVER_A: = Vector3(-2.72, 0.36, -1.33)
const LEVER_B: = Vector3(0.62, 0.36, 0.32)
const EXIT: = Vector3(3.5, 0.6, 1.94)
const WALL: = Color("#604759")
const CONCRETE: = Color("#98848b")
const RAIL: = Color("#cb9157")
const PAPER: = Color("#f5d7b6")
const INK: = Color("#433142")
var bumper: StaticBody3D
var gate_viz: MeshInstance3D
var gate_sensors: Array[MeshInstance3D] = []
var lever_a: = false
var lever_b: = false
var bank: = false
var attempt: = false
var elapsed_shot: = 0.0
var attempt_failures: = 0
var no_save: = false
var ledger: RefCounted
var visit_saved: = false

func _ready() -> void :
	no_save = "--test" in OS.get_cmdline_user_args()
	ledger = Ledger.new()
	var loaded: Error = ledger.open_launch()
	setup_input()
	make_room()
	make_ui()
	make_audio()
	director.set_motion(false)
	director.camera_button.set_pressed_no_signal(false)
	restart()
	get_viewport().size_changed.connect(fit_delivery)
	if not no_save and (loaded != OK or not ledger.can_enter("coffee", map_number())):
		complete = true
		status.text = "Finish the previous Coffee map to open this route."
		kick_button.disabled = true

func surface(spot: Vector3, size: Vector3, tint: Color, bounce: float = 0.0) -> StaticBody3D:
	var body: = StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var material: = PhysicsMaterial.new()
	material.bounce = bounce
	material.friction = 0.0
	body.physics_material_override = material
	add_child(body)
	body.position = spot
	var shape: = BoxShape3D.new()
	shape.size = size
	collider(body, shape)
	Art.box(body, Vector3.ZERO, size, tint)
	return body

func label_at(word: String, at: Vector3, scale: float) -> Label3D:
	var label: = Label3D.new()
	add_child(label)
	label.position = at
	label.pixel_size = scale
	label.font_size = 48
	label.outline_size = 5
	label.outline_modulate = INK
	label.modulate = PAPER
	label.text = word
	return label

func make_room() -> void :
	make_lighting()
	camera.position = Vector3(0, 12, 14)
	camera.size = 14.5
	camera.look_at(Vector3.ZERO)
	surface(Vector3(0, - 0.24, 0), Vector3(13.9, 0.48, 7.1), CONCRETE)
	for z in [-3.51, 3.51]:
		surface(Vector3(0, 0.25, z), Vector3(13.9, 0.5, 0.15), WALL, 0.08)
	for x in [-6.91, 6.91]:
		surface(Vector3(x, 0.25, 0), Vector3(0.15, 0.5, 7.1), WALL, 0.08)
	for i in range(11):
		var x: = -6.4 + i * 1.25
		for j in range(5):
			var z: = -2.77 + j * 1.36
			var tint: = CONCRETE.lerp(Color("#736875"), float((i * 7 + j * 3) % 5) * 0.11)
			Art.box(self, Vector3(x, 0.02, z), Vector3(1.205, 0.04, 1.31), tint)
		var brick: = WALL.lightened(float(i % 6) * 0.034)
		Art.box(self, Vector3(x, 1.22, -3.31), Vector3(1.24, 2.26, 0.36), brick)
		Art.box(self, Vector3(x, 2.38, -3.22), Vector3(1.24, 0.138, 0.51), INK)
		if i % 2 == 0:
			Art.box(self, Vector3(x, 1.48, -3.105), Vector3(0.76, 0.82, 0.052), Color("#adac8f"))
			Art.box(self, Vector3(x, 1.48, -3.066), Vector3(0.58, 0.62, 0.028), Color("#789b9b"), 0.4)
			Art.box(self, Vector3(x, 1.48, -3.032), Vector3(0.05, 0.68, 0.034), INK)
	for i in range(5):
		var x: = 4.21 + i * 0.43
		Art.box(self, Vector3(x, 0.64, -2.9), Vector3(0.39, 1.22, 0.17), Color("#6f9894"), 0.35)
	Art.box(self, Vector3(5.06, 1.41, -2.89), Vector3(2.22, 0.143, 0.35), Color("#dfad67"))
	label_at("SERVICE ALLEY", Vector3(0.6, 2.07, -3.075), 0.0086)
	bumper = surface(Vector3(-1.88, 0.28, -2.2), Vector3(2.75, 0.55, 0.26), RAIL, 0.86)
	bumper.name = "CopperBankRail"
	for n in range(7):
		var x: = -3.05 + n * 0.39
		var stripe: = Art.box(self, Vector3(x, 0.335, -2.055), Vector3(0.088, 0.17, 0.022), INK)
		stripe.rotation.z = 0.4
	label_at("BOUNCE RAIL", Vector3(-1.87, 0.7, -2.06), 0.0055)
	for pos: Vector3 in [LEVER_A, LEVER_B]:
		var plate: = Art.cylinder(self, Vector3(pos.x, 0.052, pos.z), 0.66, 0.032, INK)
		plate.name = "DeliveryLever"
		var rim: = Art.cylinder(self, Vector3(pos.x, 0.078, pos.z), 0.49, 0.029, RAIL)
		gate_sensors.append(rim)
	label_at("I", Vector3(LEVER_A.x, 0.56, LEVER_A.z), 0.006)
	label_at("II", Vector3(LEVER_B.x, 0.56, LEVER_B.z), 0.006)
	Art.box(self, Vector3(EXIT.x, 0.07, EXIT.z), Vector3(1.25, 0.11, 1.08), INK)
	gate_viz = Art.box(self, EXIT + Vector3(0, 0.2, - 0.42), Vector3(1.6, 1.37, 0.13), WALL)
	Art.box(self, EXIT + Vector3(0, 0.94, - 0.39), Vector3(1.9, 0.23, 0.27), RAIL)
	label_at("DELIVERY EXIT", EXIT + Vector3(0, 1.17, - 0.27), 0.0064)
	readout = preload("res://game/coffee_readout.gd").new()
	add_child(readout)

	readout.build()
	for tile in readout.plates:
		tile.hide()
	core = Art.oval(self, EXIT, Vector3.ONE * 0.05, INK)
	core.hide()
	make_player()

func map_number() -> int:
	return 2

func make_ui() -> void :
	super.make_ui()
	next_button.text = "Next: Morning Rush"
	for b in actions.get_children():
		if b is Button and (b.text == "Replay story" or b.text == "Story"):
			b.hide()
	workshop_button.hide()

func restart() -> void :
	lever_a = false
	lever_b = false
	bank = false
	attempt = false
	visit_saved = false
	complete = false
	unlocked = false
	pending = false
	winding = false
	fired = false
	return_pending = false
	has_goal = false
	kicks = 0
	attempt_failures = 0
	player.position = ENTRY
	pig.rotation.y = 0.72
	pig.position.y = 0
	actor.position = RIG_ORIGIN
	animator.play("Idle")
	animator.advance(0.0)
	fx.reset()
	director.reset()
	impact.reset()
	director.camera.size = 15.2
	director.camera.position = Vector3(0, 12, 14.2)
	director.camera.look_at(Vector3.ZERO)
	readout.reset()
	draw_progress()
	spawn_ball()
	status.text = "Bank the bean off the copper rail to pass levers I and II."
	fit_delivery()
	update_hud()

func spawn_ball() -> void :
	if is_instance_valid(ball):
		remove_child(ball)
		ball.queue_free()
	ball = RigidBody3D.new()
	ball.collision_layer = 4
	ball.collision_mask = 1
	ball.mass = 1.8
	ball.gravity_scale = 0.0
	ball.axis_lock_linear_y = true
	ball.linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	ball.linear_damp = 0.55
	ball.continuous_cd = true
	ball.contact_monitor = true
	ball.max_contacts_reported = 8
	var mat: = PhysicsMaterial.new()
	mat.friction = 0.0
	mat.bounce = 0.18
	ball.physics_material_override = mat
	add_child(ball)
	ball.position = START
	var sphere: = SphereShape3D.new()
	sphere.radius = RADIUS
	collider(ball, sphere)
	Art.oval(ball, Vector3.ZERO, Vector3.ONE * RADIUS, Color("#56a7e5"), 0.43)
	Art.oval(ball, Vector3(0, 0.17, 0), Vector3(0.15, 0.075, 0.15), Color("#75bff1"), 0.31)
	ball.body_entered.connect(on_contact)

func on_contact(body: Node) -> void :
	if attempt and lever_a and body == bumper:
		bank = true
		status.text = "Bank landed. Follow the bean to lever II."
		fx.fire(ball.position, 7, 1.05)

func fire_contact() -> void :
	fired = true
	pending = false
	readout.contact()
	if not is_instance_valid(kick_body) or kick_body != ball:
		return
	sampled_contact = animator.current_animation_position
	contact_gap = absf(toe_world().distance_to(ball.position) - RADIUS)
	recovery_clock = 0.0
	var contact_point: = ball.position - kick_direction * RADIUS
	ball.apply_central_impulse(kick_direction * 16)
	attempt = true
	elapsed_shot = 0.0
	impact.hit(contact_point, kick_direction)
	play_sound(0)
	status.text = "Bean in motion."

func kick() -> void :
	if not attempt and not complete:
		super.kick()

func draw_progress() -> void :
	for i in range(2):
		var active: = lever_a if i == 0 else lever_b
		var mat: = gate_sensors[i].material_override as StandardMaterial3D
		mat.albedo_color = TEAL if active else RAIL
		mat.emission = TEAL
		mat.emission_enabled = active
		mat.emission_energy_multiplier = 0.28
	gate_viz.visible = not unlocked

func fit_delivery() -> void :
	var dim: = get_viewport().get_visible_rect().size
	var portrait: = dim.x < 620
	camera.size = maxf(15.2, 15.6 / maxf(0.45, dim.x / maxf(1.0, dim.y)))
	var title: = hud.get_child(0) as Label
	title.add_theme_font_size_override("font_size", 17 if portrait else 23)
	score.add_theme_font_size_override("font_size", 17 if portrait else 25)
	status.add_theme_font_size_override("font_size", 16 if portrait else 20)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for control in actions.get_children():
		if control is Label: control.visible = not portrait
		if control is Button and (control == kick_button or control == next_button or control.text.begins_with("Retry")):
			control.custom_minimum_size.x = 72 if portrait else (0 if control == next_button else 132)
			if control == kick_button: control.text = "Kick" if portrait else "Kick  [Space]"
			elif control == next_button: control.text = "Next map" if portrait else "Next: Morning Rush"
			else: control.text = "Retry" if portrait else "Retry  [R]"

func update_hud() -> void :
	var levers: = int(lever_a) + int(lever_b)
	if get_viewport().get_visible_rect().size.x < 620:
		score.text = "01 · COFFEE  /  2 OF 3\nSERVICE ALLEY  ·  %d/2 LEVERS" % levers
	else:
		score.text = "01 · COFFEE  /  2 OF 3\nSERVICE ALLEY  ·  %d/2 LEVERS  ·  %d KICKS" % [levers, kicks]
	next_button.visible = visit_saved

func _physics_process(delta: float) -> void :
	if reset_queued or Input.is_action_just_pressed("restart"):
		if no_save or ledger.can_enter("coffee", map_number()):
			reset_queued = false
			restart()
	if complete:
		return
	advance_player(delta)
	kick_button.disabled = attempt or unlocked
	if not attempt and Input.is_action_just_pressed("kick"):
		kick()
	step_oynk_animation(delta)
	fx.tick(delta)
	impact.tick(delta, false)
	step_goal(delta)
	update_hud()

func step_goal(delta: float) -> void :
	if attempt and not unlocked:
		elapsed_shot += delta
		if not lever_a and ball.position.distance_to(LEVER_A) < 0.63:
			lever_a = true
			draw_progress()
			status.text = "Lever I tripped. Aim for a rebound on the rail."
			play_sound(1)
		if lever_a and bank and ball.position.distance_to(LEVER_B) < 0.59:
			lever_b = true
			unlocked = true
			draw_progress()
			play_sound(2)
			fx.fire(LEVER_B, 12, 1.24)
			status.text = "Both levers tripped. Walk through the delivery exit."
			attempt = false
		if not unlocked and (elapsed_shot > 6.0 or (elapsed_shot > 0.7 and ball.linear_velocity.length() < 0.48)):
			attempt = false
			attempt_failures += 1
			var hint: = returned_shot_hint()
			lever_a = false
			bank = false
			draw_progress()
			spawn_ball()
			status.text = hint
	if unlocked and Vector2(player.position.x, player.position.z).distance_to(Vector2(EXIT.x, EXIT.z)) < 0.61:
		var saved: Error = OK if no_save else ledger.record_clear("coffee", 2)
		if saved == OK:
			complete = true
			visit_saved = true
			status.text = "Service Alley clear. No district core yet."
		else:
			status.text = "Exit reached, but the checkpoint could not be saved. Step out and try again."


func returned_shot_hint() -> String:
	if not lever_a:
		return "Missed lever I. Try a different angle."
	if not bank:
		return "Lever I tripped, but the bean missed the copper rail."
	return "Good bank. The bean missed lever II."


func open_traffic() -> void :
	if visit_saved:
		get_tree().change_scene_to_file("res://morning_rush.tscn")
