extends "res://game/coffee.gd"

const GrumbleArt = preload("res://game/grumble_art.gd")
const Motion = preload("res://game/snort_motion.gd")
const Show = preload("res://game/show_fx.gd")
const HOME: = Vector3(0, 13, 18)
const LOOK: = Vector3(0, 0.48, - 0.37)
const GRUMBLE_START: = Vector3(-6.04, 0.6, 0.78)
const STATIONS: Array[Vector3] = [Vector3(-3.03, 0, - 0.63), Vector3(2.6, 0, 2.57)]
const RAILS: Array[Vector3] = [Vector3(-6.7, 0, -2.26), Vector3( - 0.36, 0, 0.93)]
const SPAN: = 5.48
const END_TIME: = 4.0
const TARGET: Array[float] = [1.55, 1.37]
const WINDOWS: Array[float] = [0.43, 0.34]
const REWIND_SPEED: = 1.98
const MAX_CHARGES: = 3
const GOAL: = Vector3(6.47, 0.69, 0.2)
const HATCH_X: = 5.49
const BRASS: = Color("#bd8e5a")
const GOLDEN: = Color("#fed281")
const MINT: = Color("#6fdbcc")
const SHALE: = Color("#343148")
const PAINT: = Color("#65536b")
const INK: = Color("#1d2534")
const RED: = Color("#8d4952")

var phase: Array[float] = [END_TIME, END_TIME]
var captured: Array[bool] = [false, false]
var time_uses: = 0
var charges: = MAX_CHARGES
var recoveries: = 0
var rewind_index: = -1
var ready_delay: = 0.0
var rewind_live: = false
var gate_shape: CollisionShape3D
var gate_model: Node3D
var hands: Array[Node3D] = []
var wheels: Array[Node3D] = []
var rail_lamps: Array[MeshInstance3D] = []
var station_lamps: Array[MeshInstance3D] = []
var catch_button: Button
var restore_button: Button
var status_hud: = ""
var fixed_view: = false
var actor: Motion
var fx: = Show.new()

func setup_input() -> void :
	super.setup_input()
	for id in ["clock_reverse", "clock_catch", "clock_restore"]:
		if not InputMap.has_action(id):
			InputMap.add_action(id)
			var e: = InputEventKey.new()
			e.physical_keycode = KEY_Q if id == "clock_reverse" else (KEY_E if id == "clock_catch" else KEY_C)
			InputMap.action_add_event(id, e)

func station_points() -> Array[Vector3]:
	return STATIONS

func rail_points() -> Array[Vector3]:
	return RAILS

func new_phase(i: int) -> float:
	return END_TIME

func max_charges() -> int:
	return MAX_CHARGES

func target_phase(i: int) -> float:
	return TARGET[i]

func target_radius(i: int) -> float:
	return WINDOWS[i]

func forward_time(i: int, delta: float) -> float:
	return minf(END_TIME, phase[i] + delta * 8.7)

func make_room() -> void :
	make_lighting()
	camera.position = HOME
	camera.look_at(LOOK)
	var env: = get_children().filter( func(n): return n is WorldEnvironment)[0] as WorldEnvironment
	env.environment.background_color = Color("#171522")
	env.environment.ambient_light_color = Color("#d4bfdb")
	env.environment.ambient_light_energy = 0.47
	static_box(Vector3(0, - 0.31, 0), Vector3(16, 0.6, 9), SHALE)
	Art.box(self, Vector3(0, - 0.5, 0), Vector3(17.85, 0.24, 10.18), Color("#30283c"))
	for x in range(-7, 8):
		for z in range(-4, 5):
			Art.box(self, Vector3(x, 0.01, z), Vector3(0.975, 0.037, 0.975), PAINT.lightened(float(posmod(x * 9 + z * 5, 5)) * 0.022))
	for z in [-4.44, 4.44]:
		static_box(Vector3(0, 0.16, z), Vector3(16, 0.33, 0.17), SHALE)
	for x in [-7.91, 7.91]:
		static_box(Vector3(x, 0.18, 0), Vector3(0.2, 0.37, 9), SHALE)
	for i in range(station_points().size()):
		build_track(i)
	build_clockwall()
	build_hatch()
	Art.cylinder(self, GOAL + Vector3(0, - 0.57, 0), 0.61, 0.24, SHALE)
	core = Art.oval(self, GOAL, Vector3(0.46, 0.65, 0.46), GOLDEN, 0.29, 0.93)
	make_player()
	add_child(fx)

func build_track(i: int) -> void :
	var o: = rail_points()[i]
	Art.box(self, o + Vector3(SPAN * 0.5, 0.065, 0), Vector3(SPAN + 0.58, 0.093, 0.86), INK)
	for z in [ - 0.46, 0.46]:
		Art.box(self, o + Vector3(SPAN * 0.5, 0.13, z), Vector3(SPAN + 0.6, 0.24, 0.075), BRASS, 0.43)
	for j in range(15):
		Art.box(self, o + Vector3(0.39 * j, 0.108, 0), Vector3(0.074, 0.017, 0.63), Color("#78666f"))
	var catch_x: = SPAN * target_phase(i) / END_TIME
	var span: = SPAN * target_radius(i) / END_TIME
	Art.box(self, o + Vector3(catch_x, 0.12, 0), Vector3(span * 2.0, 0.041, 0.77), Color("#34796e"), 0.28)
	rail_lamps.append(Art.box(self, o + Vector3(catch_x, 0.16, - 0.48), Vector3(span * 1.92, 0.061, 0.095), MINT, 0.24))
	label_at("CATCH " + str(i + 1), o + Vector3(catch_x, 0.35, 0.6), MINT, 0.0058)
	var g: = Node3D.new()
	add_child(g)
	wheels.append(g)
	build_gear(g, 0.39)
	var stand: = station_points()[i]
	Art.cylinder(self, stand + Vector3(0, 0.13, - 0.29), 0.4, 0.26, INK)
	Art.cylinder(self, stand + Vector3(0, 0.39, - 0.29), 0.26, 0.51, BRASS)
	station_lamps.append(Art.oval(self, stand + Vector3(0, 0.68, - 0.29), Vector3(0.144, 0.126, 0.15), AMBER_LOCAL(), 0.28))
	label_at("CLOCK " + str(i + 1), stand + Vector3(0, 0.22, 0.31), GOLDEN, 0.0056)

func AMBER_LOCAL() -> Color:
	return Color("#cb9462")

func build_gear(parent: Node3D, radius: float) -> void :
	var tire: = TorusMesh.new()
	tire.inner_radius = radius * 0.69
	tire.outer_radius = radius
	tire.rings = 24
	tire.ring_segments = 8
	var shell: = Art.shape(parent, tire, Vector3.ZERO, BRASS, 0.58)
	shell.rotation.x = PI * 0.5
	var hub: = Art.cylinder(parent, Vector3.ZERO, radius * 0.38, radius * 0.48, INK)
	hub.rotation.x = PI * 0.5
	for j in range(10):
		var a: = j * TAU / 10
		var arm: = Art.box(parent, Vector3(cos(a), sin(a), 0) * radius * 0.91, Vector3(radius * 0.37, radius * 0.21, radius * 0.26), GOLDEN, 0.47)
		arm.rotation.z = a
	for j in range(4):
		var a: = j * TAU / 4
		var inner: = Art.box(parent, Vector3(cos(a), sin(a), 0) * radius * 0.43, Vector3(radius * 0.59, radius * 0.095, radius * 0.14), BRASS, 0.46)
		inner.rotation.z = a

func build_clockwall() -> void :
	Art.box(self, Vector3(0, 0.84, -4.43), Vector3(15.87, 1.75, 0.34), INK)
	for x in [-6.08, -3.04, 0.0, 3.04, 6.08]:
		Art.box(self, Vector3(x, 1.07, -4.17), Vector3(2.74, 2.16, 0.31), SHALE, 0.26)
		Art.box(self, Vector3(x, 2.18, -4.16), Vector3(2.79, 0.13, 0.43), BRASS, 0.48)
	for i in range(station_points().size()):
		var x: = -3.02 + 6.04 * i
		var clock: = Node3D.new()
		add_child(clock)
		clock.position = Vector3(x, 1.52, -3.88)
		build_gear(clock, 0.71)
		var dial: = Art.cylinder(clock, Vector3(0, 0, 0.094), 0.54, 0.073, Color("#d9ae7b"))
		dial.rotation.x = PI * 0.5
		for hour in range(12):
			var a: = hour * TAU / 12
			var notch: = Art.box(clock, Vector3(cos(a) * 0.443, sin(a) * 0.443, 0.147), Vector3(0.081, 0.03, 0.036), INK)
			notch.rotation.z = a
		var hand: = Node3D.new()
		clock.add_child(hand)
		hand.position.z = 0.172
		Art.box(hand, Vector3(0, 0.191, 0), Vector3(0.047, 0.393, 0.033), RED, 0.37)
		hands.append(hand)
	label_at("OYNKOPOLIS TIMEWORKS", Vector3(0, 1.72, -3.94), GOLDEN, 0.0075)
	for x in [-6.8, -5.0, -3.3, -1.7, 0.0, 1.7, 3.3, 5.0, 6.8]:
		Art.box(self, Vector3(x, 0.03, 4.53), Vector3(0.139, 0.38, 0.31), BRASS)
		Art.oval(self, Vector3(x, 0.29, 4.56), Vector3(0.091, 0.091, 0.082), GOLDEN, 0.21, 0.48)

func build_hatch() -> void :
	for item in [Vector2(-4.5, - 0.86), Vector2(1.24, 4.5)]:
		var pair: Vector2 = item
		static_box(Vector3(HATCH_X, 0.22, (pair.x + pair.y) * 0.5), Vector3(0.36, 0.48, pair.y - pair.x), SHALE)
		Art.box(self, Vector3(HATCH_X, 0.49, (pair.x + pair.y) * 0.5), Vector3(0.42, 0.086, pair.y - pair.x), BRASS, 0.35)
	for z in [ - 0.83, 1.23]:
		Art.box(self, Vector3(HATCH_X, 0.72, z), Vector3(0.36, 1.48, 0.24), BRASS, 0.48)
	var barrier: = StaticBody3D.new()
	add_child(barrier)
	barrier.position = Vector3(HATCH_X, 0.55, 0.2)
	var box: = BoxShape3D.new()
	box.size = Vector3(0.29, 1.2, 2.12)
	collider(barrier, box)
	gate_shape = barrier.get_child(0) as CollisionShape3D
	gate_model = Node3D.new()
	barrier.add_child(gate_model)
	for j in range(8):
		var z: = - 0.87 + 0.25 * j
		Art.box(gate_model, Vector3(0, 0, z), Vector3(0.17, 1.1, 0.1), BRASS, 0.52)
	Art.box(gate_model, Vector3(0, 0.42, 0), Vector3(0.21, 0.095, 2.0), INK)
	label_at("TIME GATE", Vector3(HATCH_X, 1.54, 0.2), GOLDEN, 0.0061)

func label_at(value: String, at: Vector3, tint: Color, size: float) -> void :
	var tag: = Label3D.new()
	tag.text = value
	tag.font_size = 56
	tag.pixel_size = size
	tag.outline_size = 8
	tag.modulate = tint
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(tag)
	tag.position = at

func decorate_player() -> void :
	actor = Motion.new(GrumbleArt.build(pig, hooves))

func reset_performance() -> void :
	actor.reset()

func act_clock(id: StringName, _at: Vector3) -> void :
	if id == &"Rewind": actor.play("pulse")
	elif id == &"Celebrate": actor.play("clear")

func step_performance(delta: float, distance: float) -> void :
	actor.advance(delta, distance, fixed_view)

func make_audio() -> void :
	super.make_audio()
	sounds.append(tone(181.0, 0.27, 1.45))
	sounds.append(tone(437.0, 0.29, 1.64))

func add_stage_actions() -> void :
	kick_button.text = "Rewind  [Q]"
	catch_button = Button.new()
	catch_button.text = "Catch  [E]"
	catch_button.focus_mode = Control.FOCUS_NONE
	catch_button.custom_minimum_size = Vector2(107, 54)
	catch_button.pressed.connect(catch_gear)
	actions.add_child(catch_button)
	actions.move_child(catch_button, 1)
	restore_button = Button.new()
	restore_button.text = "Restore  [C]"
	restore_button.focus_mode = Control.FOCUS_NONE
	restore_button.custom_minimum_size.y = 54
	restore_button.pressed.connect(restore_charges)
	actions.add_child(restore_button)
	actions.move_child(restore_button, 3)
	var back: = Button.new()
	back.text = "Underground"
	back.focus_mode = Control.FOCUS_NONE
	back.custom_minimum_size.y = 54
	back.pressed.connect( func(): get_tree().change_scene_to_file("res://underground.tscn"))
	actions.add_child(back)
	actions.move_child(back, 4)
	var motion: = Button.new()
	motion.text = "Motion: on"
	motion.focus_mode = Control.FOCUS_NONE
	motion.custom_minimum_size.y = 54
	motion.pressed.connect( func():
		fixed_view = not fixed_view
		motion.text = "Motion: off" if fixed_view else "Motion: on")
	actions.add_child(motion)
	actions.move_child(motion, 5)
	next_button = Button.new()
	next_button.text = "Next: Domino Engine"
	next_button.focus_mode = Control.FOCUS_NONE
	next_button.custom_minimum_size.y = 54
	next_button.hide()
	actions.add_child(next_button)
	actions.move_child(next_button, 4)
	next_button.pressed.connect(open_domino_engine)

func open_domino_engine() -> void :
	if progress.clockwork_cleared:
		get_tree().change_scene_to_file("res://finale.tscn")

func restart() -> void :
	player.position = GRUMBLE_START
	player.velocity = Vector3.ZERO
	pig.rotation.y = PI / 2
	has_goal = false
	phase.clear()
	captured.clear()
	for i in range(station_points().size()):
		phase.append(new_phase(i))
		captured.append(false)
	charges = max_charges()
	recoveries = 0
	time_uses = 0
	rewind_index = -1
	ready_delay = 0.0
	rewind_live = false
	unlocked = false
	complete = false
	gate_shape.set_deferred("disabled", false)
	gate_model.position.y = 0.0
	core.hide()
	reset_performance()
	fx.reset()
	status.text = "Approach Clock 1. Rewind, then catch the gear in the mint zone."
	update_gears()
	update_hud()

func station_near() -> int:
	for i in range(station_points().size()):
		var p: = station_points()[i]
		if not captured[i] and (i == 0 or captured[0]) and Vector2(player.position.x, player.position.z).distance_to(Vector2(p.x, p.z)) < 0.86:
			return i
	return -1

func kick() -> void :
	if complete or unlocked or rewind_live or ready_delay > 0.0:
		return
	if charges <= 0:
		status.text = "Out of charges. Restore [C] keeps the gears you've caught."
		return
	var index: = station_near()
	if index < 0:
		status.text = "Stand next to the active clock to wind it back."
		return
	rewind_index = index
	rewind_live = true
	time_uses += 1
	charges -= 1
	act_clock(&"Rewind", station_points()[index] + Vector3(0, 0, - 0.29))
	play_sound(3)
	status.text = "Rewinding. Catch when the gear is in the mint zone."

func in_window(index: int) -> bool:
	return absf(phase[index] - target_phase(index)) <= target_radius(index)

func catch_gear() -> void :
	if not rewind_live:
		status.text = "Rewind a clock before trying to catch its gear."
		return
	var index: = rewind_index
	if station_near() != index:
		status.text = "Stay beside that clock to catch its gear."
		return
	if not in_window(index):
		status.text = "Not in the mint zone yet." if phase[index] > target_phase(index) else "The gear passed the zone. Rewind to try again."
		return
	captured[index] = true
	rewind_index = -1
	rewind_live = false
	ready_delay = 0.26
	act_clock(&"Catch", station_points()[index] + Vector3(0, 0, - 0.29))
	var p: Vector3 = wheels[index].position
	fx.fire(p, 8, 1.23, false)
	play_sound(4)
	gear_latched(index)

func gear_latched(index: int) -> void :
	if index + 1 < station_points().size():
		status.text = "Clock 1 latched. Move to Clock 2."
	else:
		open_latched_gate("Both clocks latched. The time gate is open.")

func open_latched_gate(s: String) -> void :
	unlocked = true
	gate_shape.set_deferred("disabled", true)
	core.show()
	status.text = s
	fx.fire(GOAL, 18, 1.58, true)

func restore_charges() -> void :
	if charges != 0 or rewind_live or unlocked or complete:
		return
	charges = max_charges()
	recoveries += 1
	ready_delay = 0.0
	for i in range(captured.size()):
		if not captured[i]:
			phase[i] = END_TIME
	act_clock(&"Restore", player.position)
	status.text = "Charges restored. Caught gears are still latched."
	play_sound(4)

func glow(mesh: MeshInstance3D, live: bool, lit: Color, dark: Color) -> void :
	var m: = mesh.material_override as StandardMaterial3D
	m.albedo_color = lit if live else dark
	m.emission_enabled = live
	m.emission = lit
	m.emission_energy_multiplier = 0.51

func update_gears() -> void :
	for i in range(wheels.size()):
		var x: = SPAN * phase[i] / END_TIME
		wheels[i].position = rail_points()[i] + Vector3(x, 0.46, 0)
		wheels[i].rotation.z = - x / 0.39
		hands[i].rotation.z = - TAU * 0.81 * phase[i] / END_TIME
		var live: = captured[i] or (rewind_live and rewind_index == i and in_window(i))
		glow(rail_lamps[i], live, MINT, Color("#42786d"))
		glow(station_lamps[i], live, MINT, AMBER_LOCAL())

func update_hud() -> void :
	var best: = "  /  BEST %d" % progress.clockwork_best if progress.clockwork_best > 0 else ""
	var line: = "08  CLOCKWORK CHAOS\nGRUMBLE   /   %d CHARGES   /   %d/2 GEARS%s" % [charges, captured.count(true), best]
	if line != status_hud:
		score.text = line
		status_hud = line
	restore_button.disabled = charges != 0 or rewind_live or unlocked
	next_button.visible = progress.clockwork_cleared
	catch_button.disabled = not rewind_live
	kick_button.disabled = rewind_live or ready_delay > 0.0 or unlocked or charges == 0

func clock_clear_message() -> String:
	return "Expert clear! Two rewinds." if time_uses == 2 else "Clockwork Chaos cleared!"

func record_clock_clear() -> Error:
	return progress.record_clockwork(time_uses) if not "--test" in OS.get_cmdline_user_args() else OK

func _physics_process(delta: float) -> void :
	if reset_queued or Input.is_action_just_pressed("restart"):
		reset_queued = false
		restart()
	var p: = player.position
	advance_player(delta)
	ready_delay = maxf(0.0, ready_delay - delta)
	if Input.is_action_just_pressed("clock_reverse"):
		kick()
	if Input.is_action_just_pressed("clock_restore"):
		restore_charges()
	if Input.is_action_just_pressed("clock_catch"):
		catch_gear()
	for i in range(phase.size()):
		if captured[i]:
			continue
		if rewind_live and rewind_index == i:
			phase[i] = maxf(0.0, phase[i] - delta * REWIND_SPEED)
			if phase[i] <= 0:
				rewind_live = false
				rewind_index = -1
				ready_delay = 0.4
				status.text = "Missed the catch. Rewind again." if charges > 0 else "Out of charges. Restore [C] keeps your caught gears."
		else:
			phase[i] = forward_time(i, delta)
	update_gears()
	if unlocked:
		gate_model.position.y = lerpf(gate_model.position.y, 1.65, minf(10 * delta, 1.0))
		if not fixed_view:
			core.rotate_y(delta * 2.05)
		if not complete and player.position.distance_to(GOAL) < 0.58:
			complete = true
			core.hide()
			act_clock(&"Celebrate", player.position)
			status.text = clock_clear_message()
			if record_clock_clear() != OK:
				status.text += " Progress could not be saved."
			fx.fire(GOAL, 26, 1.87, true)
			play_sound(2)
	step_performance(delta, p.distance_to(player.position))
	fx.tick(delta)
	var dims: = get_viewport().get_visible_rect().size
	camera.size = maxf(11.65, 20.0 / maxf(0.45, dims.x / maxf(dims.y, 1.0)))
	update_hud()
