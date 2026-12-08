extends "res://game/coffee.gd"

const ShowFX = preload("res://game/show_fx.gd")
const HOME: = Vector3(0, 15, 15)
const START: = Vector3(-6.52, 0.6, 0)
const GOAL: = Vector3(6.3, 0.75, 0)
const GATE_X: = 3.6
const DUSK: = Color("#172137")
const OFF: = Color("#647389")
const LIVE: = Color("#78ffce")
const BLUE: = Color("#49b8fa")
const TERMINALS: Array[Vector3] = [Vector3(-4.92, 0, -2.22), Vector3(-2.5, 0, 2.24), Vector3(1.58, 0, -2.19)]
const EXPERT_SECONDS: = 8.5

var linked: = 0
var timing_started: = false
var run_seconds: = 0.0
var door_hull: CollisionShape3D
var door_viz: Node3D
var console_lamps: Array[MeshInstance3D] = []
var cables: Array[MeshInstance3D] = []
var link_spans: Array[Vector2] = []
var link_lengths: Array[float] = []
var link_starts: Array[Vector3] = []
var link_ends: Array[Vector3] = []
var packets: Array[MeshInstance3D] = []
var link_time: Array[float] = []
var drones: Array[Node3D] = []
var fx: = ShowFX.new()
var highlight: = 0.0
var fixed_camera: = false
var motion: Button
var title_cache: = ""

func setup_input() -> void :
	super.setup_input()
	if not InputMap.has_action("activate_console"):
		InputMap.add_action("activate_console")
		var event: = InputEventKey.new()
		event.physical_keycode = KEY_E
		InputMap.action_add_event("activate_console", event)

const DistrictSet = preload("res://game/district_set.gd")
var district: Node3D

var cyber_hud_narrow: = false
var cyber_more: HFlowContainer
var cyber_buttons: Dictionary = {}
var cyber_order: Array[Node] = []

func responsive_cyber_hud() -> bool:
	return false

func _prepare_cyber_hud() -> void :
	if not is_instance_valid(actions):
		return
	cyber_order.assign(actions.get_children())
	for child in cyber_order:
		if child is Button:
			cyber_buttons[child] = [child.text, child.custom_minimum_size]
	cyber_more = HFlowContainer.new()
	cyber_more.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cyber_more.add_theme_constant_override("h_separation", 5)
	hud.add_child(cyber_more)
	get_viewport().size_changed.connect(_fit_cyber_hud)
	_fit_cyber_hud()

func _fit_cyber_hud() -> void :
	var width: = get_viewport().get_visible_rect().size.x
	cyber_hud_narrow = width < 920.0
	var portrait: = width < 620.0
	var title: = hud.get_child(0) as Label
	title.add_theme_font_size_override("font_size", 15 if cyber_hud_narrow else 23)
	score.add_theme_font_size_override("font_size", 15 if cyber_hud_narrow else 25)
	status.add_theme_font_size_override("font_size", 15 if cyber_hud_narrow else 20)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var index: = 0
	for child in cyber_order:
		if child is Label:
			child.visible = not cyber_hud_narrow
		elif child is Button:
			var defaults: Array = cyber_buttons[child]
			var secondary: bool = child == next_button or child == motion
			var destination: Node = cyber_more if portrait and secondary else actions
			if child.get_parent() != destination:
				child.reparent(destination)
			child.custom_minimum_size = Vector2(74, 46) if cyber_hud_narrow else defaults[1]
			child.add_theme_font_size_override("font_size", 14 if cyber_hud_narrow else 16)
			if child == kick_button:
				child.text = "Activate" if cyber_hud_narrow else defaults[0]
			elif str(defaults[0]).begins_with("Retry"):
				child.text = "Retry" if cyber_hud_narrow else defaults[0]
			elif child == next_button and not child.text.begins_with("Continue"):
				child.text = "Next map" if cyber_hud_narrow else defaults[0]
		if child.get_parent() == actions:
			actions.move_child(child, index)
			index += 1
	cyber_more.visible = portrait
	update_hud()


func make_ui() -> void :
	super.make_ui()
	if is_instance_valid(district):
		district.trim_hud(hud, score, status)
	if responsive_cyber_hud():
		_prepare_cyber_hud.call_deferred()

func make_room() -> void :
	make_lighting()
	var env: = get_children().filter( func(n): return n is WorldEnvironment)[0] as WorldEnvironment
	env.environment.background_color = Color("#0d152a")
	env.environment.ambient_light_color = Color("#bccdfb")
	static_box(Vector3(0, - 0.3, 0), Vector3(16, 0.6, 9), DUSK)
	for i in range(-7, 8):
		for z in range(-4, 5):
			Art.box(self, Vector3(i, 0.012, z), Vector3(0.963, 0.025, 0.963), Color("#2b3d58") if (i + z) % 2 == 0 else Color("#303a56"))
	for z in [-4.45, 4.45]:
		static_box(Vector3(0, 0.22, z), Vector3(16, 0.44, 0.23), Color("#39446d"))
	for x in [-7.93, 7.93]:
		static_box(Vector3(x, 0.22, 0), Vector3(0.24, 0.44, 9), Color("#39446d"))
	for i in range(7):
		var x: = -6.93 + i * 2.27
		var height: = 1.32 + (i % 3) * 0.4
		Art.box(self, Vector3(x, height * 0.5, -3.75), Vector3(1.31, height, 0.68), Color("#222a4c"))
		Art.box(self, Vector3(x, height + 0.05, -3.75), Vector3(1.37, 0.1, 0.75), Color("#4e5582"))
		for j in range(3):
			var tint: = Color("#7269ae") if (i + j) % 3 == 0 else Color("#4d90aa")
			Art.box(self, Vector3(x, height - 0.25 - j * 0.28, -3.395), Vector3(0.72, 0.078, 0.04), tint)
		var lamp: = OmniLight3D.new()
		lamp.light_color = Color("#8d9cff") if i % 2 else BLUE
		lamp.light_energy = 1.08
		lamp.omni_range = 3.7
		add_child(lamp)
		lamp.position = Vector3(x, 1.93, -3.12)
	for i in range(TERMINALS.size()):
		var p: = TERMINALS[i]
		Art.cylinder(self, p + Vector3(0, 0.09, 0), 0.6, 0.17, Color("#2b3049"))
		Art.box(self, p + Vector3(0, 0.54, 0), Vector3(0.62, 0.92, 0.5), Color("#383e62"), 0.33)
		Art.box(self, p + Vector3(0, 1.0, 0), Vector3(0.74, 0.14, 0.57), Color("#59627e"), 0.4)
		console_lamps.append(Art.box(self, p + Vector3(0, 0.77, 0.267), Vector3(0.44, 0.17, 0.026), OFF))
		var label: = Label3D.new()
		label.text = str(i + 1)
		label.font_size = 51
		label.pixel_size = 0.011
		label.modulate = Color("#d1d8ec")
		label.outline_size = 4
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		add_child(label)
		label.position = p + Vector3(0, 1.33, 0)
		var from: = TERMINALS[i - 1] if i > 0 else Vector3(-6.43, 0, -3.21)
		wire(from, p)
		create_drone(i)
	wire(TERMINALS[2], Vector3(GATE_X, 0, 0))
	static_box(Vector3(GATE_X, 0.75, -2.83), Vector3(0.35, 1.5, 3.28), Color("#546589"))
	static_box(Vector3(GATE_X, 0.75, 2.83), Vector3(0.35, 1.5, 3.28), Color("#546589"))
	for z in [-1.19, 1.19]:
		Art.box(self, Vector3(GATE_X, 1.08, z), Vector3(0.42, 2.16, 0.27), Color("#7777a5"), 0.4)
	Art.box(self, Vector3(GATE_X, 2.14, 0), Vector3(0.45, 0.24, 2.62), Color("#706397"), 0.33)
	var lock: = StaticBody3D.new()
	add_child(lock)
	lock.position = Vector3(GATE_X, 0.72, 0)
	door_hull = CollisionShape3D.new()
	var shape: = BoxShape3D.new()
	shape.size = Vector3(0.34, 1.44, 2.42)
	door_hull.shape = shape
	lock.add_child(door_hull)
	door_viz = Node3D.new()
	add_child(door_viz)
	door_viz.position = lock.position
	for i in range(9):
		Art.box(door_viz, Vector3(0, 0, -1.03 + i * 0.257), Vector3(0.25, 1.48, 0.108), Color("#b278b9").lerp(BLUE, float(i) / 12.0), 0.28)
	Art.cylinder(self, GOAL + Vector3(0, - 0.65, 0), 0.61, 0.21, Color("#403a61"))
	core = Art.oval(self, GOAL, Vector3(0.56, 0.82, 0.56), GOLD, 0.23, 1.0)
	add_child(fx)
	make_player()
	district = DistrictSet.new()
	add_child(district)
	district.cyber(self)

func create_drone(index: int) -> void :
	var d: = Node3D.new()
	add_child(d)
	Art.oval(d, Vector3.ZERO, Vector3(0.75, 0.32, 0.43), Color("#696088"), 0.5)
	Art.oval(d, Vector3(0, - 0.07, 0.23), Vector3(0.43, 0.13, 0.04), BLUE, 0.23, 0.65)
	for x in [ - 0.4, 0.4]:
		Art.oval(d, Vector3(x, 0, 0), Vector3(0.22, 0.11, 0.21), Color("#b682d0"), 0.24, 0.3)
	drones.append(d)
	d.position = Vector3(float(index) * 2.8 - 3.2, 1.9, -3.05)

func wire(from: Vector3, to: Vector3) -> void :
	var elbow: = Vector3(from.x, 0, to.z)
	var index: = cables.size()
	for segment in [[from, elbow], [elbow, to]]:
		var a: Vector3 = segment[0]
		var b: Vector3 = segment[1]
		if a.distance_to(b) < 0.1:
			continue
		var v: = Art.box(self, (a + b) * 0.5 + Vector3.UP * 0.045, Vector3(a.distance_to(b), 0.036, 0.072), OFF)
		v.rotation.y = atan2(a.z - b.z, b.x - a.x)
		cables.append(v)
	link_spans.append(Vector2(index, cables.size()))
	link_starts.append(from)
	link_ends.append(to)
	link_lengths.append(from.distance_to(elbow) + elbow.distance_to(to))
	packets.append(Art.oval(self, from, Vector3(0.21, 0.12, 0.21), LIVE, 0.18, 1.0))
	link_time.append(-1.0)

func ear_size(_side: int) -> Vector3:
	return Vector3(0.32, 0.45, 0.24)

func decorate_player() -> void :
	for child in pig.get_children():
		if child is MeshInstance3D:
			var m: = child.material_override as StandardMaterial3D
			if m.albedo_color.r > 0.65:
				m.albedo_color = BLUE.lerp(Color("#5b74df"), 0.3)
	var visor: = Art.box(pig, Vector3(0, 0.265, 0.743), Vector3(0.66, 0.24, 0.112), Color("#1d2748"), 0.55)
	Art.box(visor, Vector3(0, 0.012, 0.066), Vector3(0.49, 0.1, 0.024), Color("#7dfff3"))
	for i in range(3):
		var quiff: = Art.oval(pig, Vector3(0.045, 0.51 + i * 0.085, 0.11 - i * 0.14), Vector3(0.29, 0.45, 0.24), BLUE, 0.18)
		quiff.rotation.x = - 0.3
	Art.box(pig, Vector3(0, 0.26, - 0.26), Vector3(0.73, 0.13, 0.53), Color("#29315b"), 0.3)

func add_stage_actions() -> void :
	kick_button.text = "Activate  [E]"
	var back: = Button.new()
	back.text = "Warehouse"
	back.focus_mode = Control.FOCUS_NONE
	back.custom_minimum_size.y = 54
	back.pressed.connect( func(): get_tree().change_scene_to_file("res://warehouse.tscn"))
	actions.add_child(back)
	actions.move_child(back, 2)
	motion = Button.new()
	motion.text = "Camera: on"
	motion.focus_mode = Control.FOCUS_NONE
	motion.custom_minimum_size.y = 54
	motion.pressed.connect( func():
		fixed_camera = not fixed_camera
		motion.text = "Camera: off" if fixed_camera else "Camera: on")
	actions.add_child(motion)
	actions.move_child(motion, 3)
	next_button = Button.new()
	next_button.text = "Next: Festival Frenzy"
	next_button.focus_mode = Control.FOCUS_NONE
	next_button.custom_minimum_size.y = 54
	next_button.hide()
	next_button.pressed.connect(open_festival)
	actions.add_child(next_button)
	actions.move_child(next_button, 3)

func open_festival() -> void :
	if complete or progress.cyber_cleared:
		get_tree().change_scene_to_file("res://festival.tscn")

func restart() -> void :
	player.position = START
	player.velocity = Vector3.ZERO
	pig.rotation.y = PI / 2
	has_goal = false
	linked = 0
	run_seconds = 0.0
	timing_started = false
	complete = false
	unlocked = false
	highlight = 0.0
	door_hull.disabled = false
	door_viz.position.y = 0.72
	core.hide()
	fx.reset()
	for lamp in console_lamps:
		paint(lamp, false)
	for cable in cables:
		paint(cable, false)
	for i in range(packets.size()):
		packets[i].hide()
		link_time[i] = -1.0
	camera.position = HOME
	camera.size = 19.8
	camera.look_at(Vector3.ZERO)
	status.text = "Glitch: restore the district’s terminal circuit."
	update_hud()

func paint(part: MeshInstance3D, on: bool) -> void :
	var tint: = part.material_override as StandardMaterial3D
	tint.albedo_color = LIVE if on else OFF
	tint.emission = LIVE
	tint.emission_enabled = on
	tint.emission_energy_multiplier = 0.83

func kick() -> void :
	if complete or unlocked:
		return
	var near_index: = -1
	var best: = 1.02
	for i in range(TERMINALS.size()):
		var pos: = TERMINALS[i]
		var gap: = Vector2(player.position.x - pos.x, player.position.z - pos.z).length()
		if gap < best:
			near_index = i
			best = gap
	if near_index < 0:
		status.text = "Get closer to a terminal."
		return
	if near_index < linked:
		status.text = "This terminal is already online."
		return
	if near_index != linked:
		status.text = "This terminal is waiting on an earlier connection."
		return
	timing_started = true
	paint(console_lamps[linked], true)
	power_link(linked)
	fx.fire(TERMINALS[linked] + Vector3.UP * 0.55, 13, 1.55, true)
	linked += 1
	play_sound(1)
	status.text = "Terminal %d online." % linked
	if linked == TERMINALS.size():
		power_link(linked)
		unlocked = true
		door_hull.set_deferred("disabled", true)
		core.show()
		highlight = 1.15
		fx.fire(Vector3(GATE_X, 0.82, 0), 24, 2.22, true)
		status.text = circuit_pickup_text()
		play_sound(2)

func power_link(index: int) -> void :
	var span: = link_spans[index]
	for i in range(int(span.x), int(span.y)):
		paint(cables[i], true)
	link_time[index] = 0.0

func update_hud() -> void :
	next_button.visible = complete or progress.cyber_cleared
	var best: = "  /  BEST %.2fs" % (float(progress.cyber_time_ms) * 0.001) if progress.cyber_time_ms > 0 else ""
	var label: = "04  CYBER DISTRICT\nGLITCH   /   %d/3 TERMINALS   /   %.1fs%s" % [linked, run_seconds, best]
	if label != title_cache:
		title_cache = label
		score.text = title_cache

func _physics_process(delta: float) -> void :
	if reset_queued or Input.is_action_just_pressed("restart"):
		reset_queued = false
		restart()
	advance_player(delta)
	if player.velocity.length() > 0.12:
		timing_started = true
	if timing_started and not complete:
		run_seconds += delta
	kick_button.disabled = complete or unlocked
	if Input.is_action_just_pressed("activate_console"):
		kick()
	if unlocked:
		door_viz.position.y = move_toward(door_viz.position.y, 2.55, delta * 3.7)
		core.position.y = GOAL.y + sin(elapsed * 4) * 0.11
		core.rotate_y(delta * 2.2)
		if not complete and player.position.distance_to(GOAL) < 0.6:
			complete = true
			core.hide()
			fx.fire(GOAL, 32, 2.63, true)
			highlight = 1.2
			play_sound(2)
			var ms: = maxi(1, roundi(run_seconds * 1000.0))
			var saved: = record_cyber_clear(ms)
			status.text = circuit_clear_text()
			if saved != OK:
				status.text += " Progress could not be saved."
	update_show(delta)
	update_hud()

func update_show(delta: float) -> void :
	fx.tick(delta)
	for i in range(drones.size()):
		drones[i].position.x = float(i) * 2.8 - 3.2 + sin(elapsed * 0.47 + i * 0.9) * 1.06
		drones[i].position.y = 1.88 + sin(elapsed * 2.1 + i * 0.7) * 0.13
	for i in range(packets.size()):
		if link_time[i] < 0:
			continue
		link_time[i] += delta * 8.0
		var distance: = link_time[i]
		var from: = link_starts[i]
		var to: = link_ends[i]
		var elbow: = Vector3(from.x, 0, to.z)
		var first: = from.distance_to(elbow)
		if distance >= link_lengths[i]:
			packets[i].hide()
			link_time[i] = -1
			fx.fire(to + Vector3.UP * 0.1, 7, 1.08)
		else:
			packets[i].show()
			var next: = from.lerp(elbow, distance / maxf(0.001, first)) if distance < first else elbow.lerp(to, (distance - first) / maxf(0.001, link_lengths[i] - first))
			packets[i].position = next + Vector3.UP * 0.11
	highlight = maxf(0, highlight - delta)
	if fixed_camera:
		camera.position = HOME
		camera.size = 19.8
		camera.look_at(Vector3.ZERO)
		return
	var aim: = Vector3(1.45, 0, 0) if highlight > 0.0 and not fixed_camera else Vector3.ZERO
	var size: = 14.9 if highlight > 0.0 and not fixed_camera else 16.0
	camera.position = camera.position.lerp(HOME + aim, minf(delta * 5, 1))
	camera.size = lerpf(camera.size, size, minf(delta * 5, 1))
	camera.look_at(camera.position - HOME)

func circuit_pickup_text() -> String:
	return "Circuit restored. Recover the core."

func circuit_clear_text() -> String:
	return "Circuit restored. Expert clear!" if run_seconds <= EXPERT_SECONDS else "Cyber District cleared!"

func record_cyber_clear(ms: int) -> Error:
	return progress.record_cyber(ms) if not "--test" in OS.get_cmdline_user_args() else OK
