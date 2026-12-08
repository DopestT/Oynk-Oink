extends "res://game/coffee.gd"

const Show = preload("res://game/show_fx.gd")
const NibblesArt = preload("res://game/nibbles_art.gd")
const Motion = preload("res://game/snort_motion.gd")
const HOME: = Vector3(0, 13, 18)
const LOOK: = Vector3(0, 0.48, - 0.36)
const ENTRY: Array[Vector3] = [Vector3(-5.08, 0, -2.13), Vector3(0.04, 0, 2.06)]
const EXIT: Array[Vector3] = [Vector3( - 0.79, 0, -1.33), Vector3(4.53, 0, 0.95)]
const WALL_X: = [-2.72, 2.55]
const START_NIBBLES: = Vector3(-6.1, 0.6, 0.46)
const ORE_START: = Vector3(4.34, 0.37, 3.13)
const RECEIVER: = Vector3(6.76, 0, 3.13)
const GOAL: = Vector3(6.51, 0.69, -1.1)
const SHALE: = Color("#353249")
const CLAY: = Color("#704b4c")
const BRONZE: = Color("#c88b58")
const TUNNEL: = Color("#3b6572")
const MINT: = Color("#80e3d1")
const AMBER: = Color("#f0bc72")

var route: Array[Curve3D] = []
var mouths: Array[MeshInstance3D] = []
var relays: Array[MeshInstance3D] = []
var mouth_live: Array[bool] = [false, false]
var active: = -1
var distance_along: = 0.0
var target_along: = -1.0
var digs: = 0
var fixed_view: = false
var press_guard: = 0.0
var burrow_marker: Node3D
var ore: RigidBody3D
var ore_guard: StaticBody3D
var ore_gate: CollisionShape3D
var receiver_light: MeshInstance3D
var wheel: Node3D
var last_ore_x: = 0.0
var performer: Motion
var fx: = Show.new()
var last_score: = ""

func setup_input() -> void :
	super.setup_input()
	if not InputMap.has_action("burrow"):
		InputMap.add_action("burrow")
		var e: = InputEventKey.new()
		e.physical_keycode = KEY_E
		InputMap.action_add_event("burrow", e)

func mine_entries() -> Array[Vector3]:
	return ENTRY

func mine_exits() -> Array[Vector3]:
	return EXIT

func mine_bends() -> Array[Vector3]:
	return [Vector3(-3.68, 0, -2.04), Vector3(-1.92, 0, -1.43), Vector3(1.58, 0, 1.99), Vector3(3.42, 0, 1.08)]

func mine_wall_positions() -> Array:
	return WALL_X

func mine_goal() -> Vector3:
	return GOAL

func uses_mill() -> bool:
	return true

func tunnel_available(i: int) -> bool:
	return not mouth_live[i] and (i == 0 or mouth_live[i - 1])

func make_room() -> void :
	make_lighting()
	camera.position = HOME
	camera.look_at(LOOK)
	var env: = get_children().filter( func(n): return n is WorldEnvironment)[0] as WorldEnvironment
	env.environment.background_color = Color("#161b28")
	env.environment.ambient_light_color = Color("#b1c3d7")
	env.environment.ambient_light_energy = 0.47
	static_box(Vector3(0, - 0.31, 0), Vector3(16, 0.6, 9), SHALE)
	Art.box(self, Vector3(0, - 0.49, 0), Vector3(17.86, 0.24, 10.2), Color("#263344"))
	for x in range(-7, 8):
		for z in range(-4, 5):
			Art.box(self, Vector3(x, 0.013, z), Vector3(0.98, 0.027, 0.978), CLAY.darkened(0.08 + float(posmod(x * 13 + z * 7, 5)) * 0.041))
	for z in [-4.45, 4.45]:
		static_box(Vector3(0, 0.17, z), Vector3(16, 0.34, 0.17), SHALE)
	for x in [-7.92, 7.92]:
		static_box(Vector3(x, 0.17, 0), Vector3(0.19, 0.34, 9), SHALE)
	var bends: = mine_bends()
	for i in range(mine_entries().size()):
		var c: = Curve3D.new()
		c.bake_interval = 0.065
		c.add_point(mine_entries()[i])
		c.add_point(bends[i * 2], Vector3( - 0.33, 0, - 0.08), Vector3(0.36, 0, 0.11))
		c.add_point(bends[i * 2 + 1], Vector3( - 0.37, 0, - 0.1), Vector3(0.37, 0, 0.11))
		c.add_point(mine_exits()[i])
		route.append(c)
		lay_tunnel(c)
		build_wall(float(mine_wall_positions()[i]), c.sample_baked(c.get_baked_length() * 0.51).z)
		build_port(mine_entries()[i], "DIG " + str(i + 1), AMBER)
		build_port(mine_exits()[i], "UP " + str(i + 1), MINT)
		var relay: = Art.cylinder(self, mine_exits()[i] + Vector3(0.32, 0.115, - 0.67), 0.135, 0.21, BRONZE)
		relays.append(Art.oval(relay, Vector3.UP * 0.16, Vector3(0.113, 0.124, 0.109), MINT, 0.14))
	burrow_marker = Node3D.new()
	add_child(burrow_marker)
	var arrow: = Art.box(burrow_marker, Vector3(0, 0.055, 0), Vector3(0.18, 0.048, 0.46), MINT, 0.33)
	arrow.rotation.y = PI / 2
	for x in [ - 0.22, 0.19]:
		Art.oval(burrow_marker, Vector3(x, 0.17, 0), Vector3(0.13, 0.12, 0.17), AMBER, 0.18, 0.55)
	Art.oval(burrow_marker, Vector3(0, 0.058, 0), Vector3(0.42, 0.09, 0.32), TUNNEL, 0.33, 0.55)
	if uses_mill(): build_mill()
	build_mine()
	Art.cylinder(self, mine_goal() + Vector3(0, - 0.57, 0), 0.55, 0.24, SHALE)
	core = Art.oval(self, mine_goal(), Vector3(0.45, 0.64, 0.45), AMBER, 0.28, 0.89)
	make_player()
	add_child(fx)

func lay_tunnel(c: Curve3D) -> void :
	var total: float = c.get_baked_length()
	var blocks: = int(ceilf(total / 0.19))
	for i in range(blocks):
		var a: = c.sample_baked(total * i / blocks)
		var b: = c.sample_baked(total * (i + 1) / blocks)
		var v: = b - a
		var s: = Art.box(self, (a + b) * 0.5 + Vector3.UP * 0.064, Vector3(0.86, 0.038, v.length() + 0.037), TUNNEL.darkened(0.28))
		s.rotation.y = atan2(v.x, v.z)
		if i % 3 == 0:
			Art.oval(self, (a + b) * 0.5 + Vector3.UP * 0.091, Vector3(0.058, 0.023, 0.068), MINT, 0.17, 0.33)

func build_wall(x: float, z: float) -> void :
	var face: = StaticBody3D.new()
	face.collision_layer = 16
	face.collision_mask = 0
	add_child(face)
	face.position = Vector3(x, 0.49, 0)
	var h: = BoxShape3D.new()
	h.size = Vector3(0.34, 1.06, 8.88)
	collider(face, h)
	for edges in [Vector2(-4.4, z - 0.73), Vector2(z + 0.73, 4.4)]:
		var r: float = edges.y - edges.x
		var center: float = (edges.x + edges.y) * 0.5
		if r < 0.05:
			continue
		Art.box(self, Vector3(x, 0.36, center), Vector3(0.39, 0.72, r), SHALE)
		Art.box(self, Vector3(x, 0.76, center), Vector3(0.49, 0.1, r), BRONZE, 0.41)
		for i in range(int(ceilf(r / 0.64))):
			Art.box(self, Vector3(x, 0.43, edges.x + 0.18 + i * 0.53), Vector3(0.44, 0.45, 0.077), Color("#776372"), 0.19)
	for nudge in [ - 0.65, 0.65]:
		Art.box(self, Vector3(x, 0.48, z + nudge), Vector3(0.45, 0.93, 0.15), BRONZE, 0.34)
	Art.box(self, Vector3(x, 0.92, z), Vector3(0.48, 0.16, 1.41), BRONZE, 0.51)

func label_at(value: String, at: Vector3, tint: Color) -> void :
	var label: = Label3D.new()
	label.text = value
	label.font_size = 56
	label.pixel_size = 0.006
	label.outline_size = 8
	label.modulate = tint
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(label)
	label.position = at

func build_port(pos: Vector3, value: String, tint: Color) -> void :
	Art.cylinder(self, pos + Vector3.UP * 0.091, 0.518, 0.101, BRONZE)
	mouths.append(Art.cylinder(self, pos + Vector3.UP * 0.151, 0.39, 0.027, TUNNEL))
	label_at(value, pos + Vector3(0, 0.27, 0.586), tint)

func build_mill() -> void :
	Art.box(self, Vector3(5.42, 0.056, 3.14), Vector3(2.61, 0.051, 0.96), TUNNEL)
	for k in range(8):
		Art.box(self, Vector3(4.13 + k * 0.34, 0.085, 3.14), Vector3(0.116, 0.027, 0.93), BRONZE)
	for z in [2.62, 3.65]:
		Art.box(self, Vector3(5.41, 0.154, z), Vector3(2.62, 0.245, 0.082), BRONZE, 0.38)
	ore_guard = StaticBody3D.new()
	ore_guard.collision_layer = 8
	ore_guard.collision_mask = 0
	add_child(ore_guard)
	ore_guard.position = Vector3(4.79, 0.27, 3.13)
	var shape: = BoxShape3D.new()
	shape.size = Vector3(0.14, 0.52, 0.87)
	collider(ore_guard, shape)
	ore_gate = ore_guard.get_child(0) as CollisionShape3D
	Art.box(ore_guard, Vector3.ZERO, shape.size, BRONZE, 0.38)
	receiver_light = Art.oval(self, RECEIVER + Vector3(0, 0.22, - 0.31), Vector3(0.161, 0.157, 0.153), AMBER, 0.24)
	label_at("PUMP", RECEIVER + Vector3(0, 0.45, - 0.65), AMBER)
	wheel = Node3D.new()
	add_child(wheel)
	wheel.position = Vector3(6.37, 0.83, -3.4)
	var rim: = TorusMesh.new()
	rim.inner_radius = 0.56
	rim.outer_radius = 0.64
	var shell: = Art.shape(wheel, rim, Vector3.ZERO, BRONZE, 0.4)
	shell.rotation.x = PI * 0.5
	for i in range(6):
		var theta: = i * TAU / 6
		var spoke: = Art.box(wheel, Vector3(cos(theta) * 0.32, sin(theta) * 0.32, 0), Vector3(0.61, 0.055, 0.074), BRONZE)
		spoke.rotation.z = theta
	Art.oval(wheel, Vector3.ZERO, Vector3(0.143, 0.14, 0.101), AMBER, 0.31, 0.43)

func build_mine() -> void :
	Art.box(self, Vector3(0, 0.62, -4.44), Vector3(15.84, 1.3, 0.41), SHALE)
	for i in range(11):
		var x: = -7.18 + i * 1.43
		var h: = 0.88 + float((i * 13) % 5) * 0.19
		var p: = Art.box(self, Vector3(x, h * 0.5, -4.04), Vector3(1.14, h, 0.54), Color("#565369").lightened((i % 3) * 0.045))
		p.rotation.z = sin(i * 3.25) * 0.095
		if i % 2 == 0:
			Art.oval(self, Vector3(x, h + 0.11, -3.99), Vector3(0.13, 0.18, 0.15), MINT, 0.2, 0.48)
	for i in range(8):
		var x: = -6.74 + i * 1.92
		Art.box(self, Vector3(x, 0.077, 4.54), Vector3(0.151, 0.46, 0.2), BRONZE, 0.28)
		Art.oval(self, Vector3(x, 0.324, 4.58), Vector3(0.082, 0.105, 0.082), AMBER, 0.18, 0.54)
	label_at("GLOWROOT MINE", Vector3(0.1, 1.88, -4.08), MINT)

func decorate_player() -> void :
	performer = Motion.new(NibblesArt.build(pig, hooves))

func reset_performance() -> void :
	performer.reset()

func play_clear() -> void :
	performer.play("clear")

func step_performance(delta: float, distance: float) -> void :
	performer.advance(delta, distance, fixed_view)

func on_dive(_i: int) -> void :
	pass

func on_surface(_i: int, _far: bool) -> void :
	pass

func make_audio() -> void :
	super.make_audio()
	sounds.append(tone(127.0, 0.19, 1.75))
	sounds.append(tone(456.0, 0.22, 1.56))

func add_stage_actions() -> void :
	kick_button.text = "Burrow  [E]"
	var back: = Button.new()
	back.text = "Scrapyard"
	back.focus_mode = Control.FOCUS_NONE
	back.custom_minimum_size.y = 54
	back.pressed.connect( func(): get_tree().change_scene_to_file("res://scrapyard.tscn"))
	actions.add_child(back)
	actions.move_child(back, 2)
	var motion: = Button.new()
	motion.text = "Motion: on"
	motion.focus_mode = Control.FOCUS_NONE
	motion.custom_minimum_size.y = 54
	motion.pressed.connect( func():
		fixed_view = not fixed_view
		motion.text = "Motion: off" if fixed_view else "Motion: on")
	actions.add_child(motion)
	actions.move_child(motion, 3)
	next_button = Button.new()
	next_button.text = "Next: Clockwork"
	next_button.focus_mode = Control.FOCUS_NONE
	next_button.custom_minimum_size.y = 54
	next_button.hide()
	actions.add_child(next_button)
	actions.move_child(next_button, 3)
	next_button.pressed.connect(open_clockwork)

func open_clockwork() -> void :
	if progress.underground_cleared:
		get_tree().change_scene_to_file("res://clockwork.tscn")

func position_ore() -> void :
	if is_instance_valid(ore):
		remove_child(ore)
		ore.queue_free()
	ore = RigidBody3D.new()
	ore.mass = 1.2
	ore.gravity_scale = 0.0
	ore.linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	ore.linear_damp = 0.49
	ore.collision_layer = 4
	ore.collision_mask = 9
	ore.axis_lock_linear_y = true
	ore.continuous_cd = true
	add_child(ore)
	ore.position = ORE_START
	ore.freeze = true
	var hull: = SphereShape3D.new()
	hull.radius = 0.29
	collider(ore, hull)
	Art.oval(ore, Vector3.ZERO, Vector3(0.3, 0.3, 0.3), Color("#6aadac"), 0.47)
	for y in [ - 0.19, 0.19]:
		Art.oval(ore, Vector3(0, y, 0.171), Vector3(0.13, 0.12, 0.152), MINT, 0.35, 0.3)

func mine_spawn() -> Vector3:
	return START_NIBBLES

func restart() -> void :
	active = -1
	distance_along = 0.0
	target_along = -1.0
	digs = 0
	press_guard = 0.0
	unlocked = false
	complete = false
	mouth_live = [false, false]
	player.collision_mask = 17
	player.position = mine_spawn()
	player.velocity = Vector3.ZERO
	has_goal = false
	pig.show()
	pig.rotation.y = PI / 2
	burrow_marker.hide()
	reset_performance()
	fx.reset()
	if uses_mill():
		ore_gate.set_deferred("disabled", false)
		var m: = receiver_light.material_override as StandardMaterial3D
		m.emission_enabled = false
		last_ore_x = ORE_START.x
		wheel.rotation.z = 0.0
		position_ore()
	core.hide()
	for i in range(mine_entries().size()):
		var light_mat: = relays[i].material_override as StandardMaterial3D
		light_mat.emission_enabled = false
		light_mat.albedo_color = TUNNEL
	status.text = "Find the DIG 1 mouth. Burrow [E], then move through the tunnel."
	update_hud()
	refresh_action()

func floor_distance(p: Vector3) -> float:
	return Vector2(player.position.x, player.position.z).distance_to(Vector2(p.x, p.z))

func kick() -> void :
	if press_guard > 0.0 or complete:
		return
	if active >= 0:
		var len: = route[active].get_baked_length()
		if distance_along < 0.17:
			leave_tunnel(active, false)
		elif len - distance_along < 0.17:
			leave_tunnel(active, true)
		else:
			status.text = "Nibbles is below the wall. Surface at a tunnel mouth."
		return
	for i in range(mine_entries().size()):
		if tunnel_available(i) and floor_distance(mine_entries()[i]) < 0.6:
			active = i
			distance_along = 0.0
			target_along = -1.0
			has_goal = false
			player.collision_mask = 1
			player.velocity = Vector3.ZERO
			player.position = mine_entries()[i] + Vector3.DOWN * 0.2
			burrow_marker.position = mine_entries()[i] + Vector3.UP * 0.12
			burrow_marker.show()
			pig.hide()
			on_dive(i)
			digs += 1
			press_guard = 0.16
			fx.fire(mine_entries()[i], 11, 1.17, false)
			play_sound(3)
			status.text = "Below the wall. Tap the far mouth, or move right. Surface [E] there."
			return
	status.text = "Move beside an unsealed DIG mouth before burrowing."

func leave_tunnel(i: int, on_far_side: bool) -> void :
	var mouth: = mine_exits()[i] if on_far_side else mine_entries()[i]
	active = -1
	target_along = -1.0
	has_goal = false
	player.position = mouth + Vector3.UP * 0.6
	player.velocity = Vector3.ZERO
	player.collision_mask = 17
	pig.show()
	burrow_marker.hide()
	on_surface(i, on_far_side)
	press_guard = 0.17
	fx.fire(mouth, 14, 1.28, false)
	play_sound(4)
	if not on_far_side:
		status.text = "Back at the entry. Try moving all the way through."
		return
	mouth_live[i] = true
	var relay: = relays[i].material_override as StandardMaterial3D
	relay.albedo_color = MINT
	relay.emission = MINT
	relay.emission_enabled = true
	relay.emission_energy_multiplier = 0.7
	relay_surfaced(i)

func relay_surfaced(i: int) -> void :
	if i == 0:
		status.text = "First relay up. The second tunnel is ready."
		return
	ore_gate.set_deferred("disabled", true)
	ore.freeze = false
	ore.linear_velocity = Vector3(5.04, 0, 0)
	status.text = "Second relay up. Follow the ore to the pump."

func _unhandled_input(event: InputEvent) -> void :
	if active < 0:
		super._unhandled_input(event)
		return
	var point: = Vector2.ZERO
	if event is InputEventScreenTouch and event.pressed:
		point = event.position
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		point = event.position
	else:
		return
	var projected: Variant = Plane(Vector3.UP, 0).intersects_ray(camera.project_ray_origin(point), camera.project_ray_normal(point))
	if projected is Vector3:
		target_along = route[active].get_closest_offset(projected)

func advance_burrow(delta: float) -> void :
	var c: = route[active]
	var dx: = Input.get_axis("left", "right")
	if absf(dx) > 0.05:
		target_along = -1.0
	elif target_along >= 0.0:
		if absf(target_along - distance_along) > 0.039:
			dx = signf(target_along - distance_along)
		else:
			distance_along = target_along
			target_along = -1.0
	var len: = c.get_baked_length()
	distance_along = clampf(distance_along + dx * 3.7 * delta, 0.0, len)
	var p: = c.sample_baked(distance_along)
	player.position = p + Vector3.DOWN * 0.2
	burrow_marker.position = p + Vector3.UP * 0.124
	var tangent: = c.sample_baked(clampf(distance_along + 0.13, 0.0, len)) - c.sample_baked(clampf(distance_along - 0.13, 0.0, len))
	burrow_marker.rotation.y = atan2(tangent.x, tangent.z) - PI * 0.5

func refresh_action() -> void :
	var wording: = "Surface  [E]" if active >= 0 else "Burrow  [E]"
	if kick_button.text != wording:
		kick_button.text = wording

func update_hud() -> void :
	var state: = "BELOW SURFACE" if active >= 0 else "ABOVE GROUND"
	var best: = "  /  BEST %d" % progress.underground_best if progress.underground_best > 0 else ""
	var text: = "07  UNDERGROUND ADVENTURE\nNIBBLES   /   %s   /   %d/2 RELAYS%s" % [state, mouth_live.count(true), best]
	if text != last_score:
		score.text = text
		last_score = text
	next_button.visible = progress.underground_cleared

func ore_received() -> void :
	unlocked = true
	ore.linear_velocity = Vector3.ZERO
	ore.freeze = true
	var mat: = receiver_light.material_override as StandardMaterial3D
	mat.emission = MINT
	mat.emission_enabled = true
	mat.emission_energy_multiplier = 0.81
	core.show()
	status.text = "Ore reached the pump. Recover the core."
	fx.fire(RECEIVER, 20, 1.42, true)
	play_sound(2)

func mine_clear_message() -> String:
	return "Expert clear! Both tunnels in two digs." if digs == 2 else "Underground Adventure cleared!"

func record_mine_clear() -> Error:
	return progress.record_underground(digs) if not "--test" in OS.get_cmdline_user_args() else OK

func _physics_process(delta: float) -> void :
	if reset_queued or Input.is_action_just_pressed("restart"):
		reset_queued = false
		restart()
	press_guard = maxf(0.0, press_guard - delta)
	if Input.is_action_just_pressed("burrow"):
		kick()
	if active >= 0:
		advance_burrow(delta)
	else:
		var last: = player.position
		advance_player(delta)
		step_performance(delta, last.distance_to(player.position))
	if uses_mill() and mouth_live[1] and not unlocked and ore.position.x >= RECEIVER.x - 0.23 and absf(ore.position.z - RECEIVER.z) < 0.42:
		ore_received()
	if unlocked:
		if not fixed_view:
			if is_instance_valid(wheel): wheel.rotate_z(delta * 2.15)
			core.rotate_y(delta * 1.7)
		if not complete and active < 0 and player.position.distance_to(mine_goal()) < 0.59:
			complete = true
			core.hide()
			play_clear()
			status.text = mine_clear_message()
			if record_mine_clear() != OK:
				status.text += " Progress could not be saved."
			fx.fire(mine_goal(), 24, 2.15, true)
			play_sound(2)
	fx.tick(delta)
	var dims: = get_viewport().get_visible_rect().size
	camera.size = maxf(11.65, 20.0 / maxf(0.45, dims.x / maxf(dims.y, 1.0)))
	refresh_action()
	update_hud()
