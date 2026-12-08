extends "res://game/coffee.gd"

const SWITCH_SPOT: = Vector3(-1.7, 0.0, -2.25)
const JUNCTION: = Vector3(0.15, 0.0, 0.0)
const RECEIVER: = Vector3(4.75, 0.0, -2.45)
const TRAFFIC_CORE: = Vector3(6.5, 0.75, -2.45)
const OFF_COLOR: = Color("#60697c")
const ON_COLOR: = Color("#88e991")
const ROAD: = Color("#292f43")
const TILE: = Color("#697686")
const ShowFX = preload("res://game/show_fx.gd")
const CAMERA_HOME: = Vector3(0, 12, 15)
const REPLAY_FRAME: = 1.0 / 30.0

var signal_lamp: MeshInstance3D
var track_arm: MeshInstance3D
var tram: Node3D
var redirect_button: Button
var switch_on: = false
var routed: = false
var approach: = false
var returned_after_block: = false
var blocked_clock: = 0.0
var signal_material: StandardMaterial3D
var label_text: = ""
var show_fx: = ShowFX.new()
var replay_ball: MeshInstance3D
var replay_button: Button
var trace: = PackedVector3Array()
var trace_clock: = 0.0
var replay_clock: = -1.0
var replay_pop: = false
var route_look: = 0.0
var core_look: = 0.0
var path_lamps: Array[MeshInstance3D] = []
var reduced_motion: = false
var motion_button: Button
var show_ended: = false
const Readout = preload("res://game/traffic_readout.gd")
var readout: Node3D
var redirect_sample: = -1
var lane_passed: = 0

func setup_input() -> void :
	super.setup_input()
	if not InputMap.has_action("redirect"):
		InputMap.add_action("redirect")
		var event: = InputEventKey.new()
		event.physical_keycode = KEY_E
		InputMap.action_add_event("redirect", event)

const DistrictSet = preload("res://game/district_set.gd")
var district: Node3D

var traffic_hud_narrow: = false
var traffic_extra_actions: HFlowContainer
var traffic_action_order: Array[Node] = []
var traffic_action_defaults: Dictionary = {}

func responsive_traffic_hud() -> bool:
	return false

func _prepare_traffic_hud() -> void :
	if not is_instance_valid(actions):
		return
	traffic_action_order.assign(actions.get_children())
	for child in traffic_action_order:
		if child is Button:
			traffic_action_defaults[child] = [child.text, child.custom_minimum_size]
	traffic_extra_actions = HFlowContainer.new()
	traffic_extra_actions.add_theme_constant_override("h_separation", 5)
	traffic_extra_actions.add_theme_constant_override("v_separation", 4)
	traffic_extra_actions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(traffic_extra_actions)
	get_viewport().size_changed.connect(_fit_traffic_hud)
	_fit_traffic_hud()

func _fit_traffic_hud() -> void :
	var view: = get_viewport().get_visible_rect().size
	traffic_hud_narrow = view.x < 920.0
	var split_actions: = view.x < 620.0
	var title: = hud.get_child(0) as Label
	title.add_theme_font_size_override("font_size", 15 if traffic_hud_narrow else 23)
	score.add_theme_font_size_override("font_size", 15 if traffic_hud_narrow else 25)
	status.add_theme_font_size_override("font_size", 15 if traffic_hud_narrow else 20)

	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if is_instance_valid(readout) and is_instance_valid(readout.label):
		readout.label.add_theme_font_size_override("font_size", 14 if traffic_hud_narrow else 20)
	for child in traffic_action_order:
		if child is Label:
			child.visible = not traffic_hud_narrow
		elif child is Button:
			var secondary: bool = child == next_button or child == replay_button or child == motion_button
			var parent: Node = traffic_extra_actions if split_actions and secondary else actions
			if child.get_parent() != parent:
				child.reparent(parent)
			var defaults: Array = traffic_action_defaults[child]
			child.custom_minimum_size = Vector2(74, 46) if traffic_hud_narrow else defaults[1]
			child.add_theme_font_size_override("font_size", 14 if traffic_hud_narrow else 16)
			if child == kick_button:
				child.text = "Kick" if traffic_hud_narrow else defaults[0]
			elif child == redirect_button:
				child.text = "Redirect" if traffic_hud_narrow else defaults[0]
			elif str(defaults[0]).begins_with("Retry"):
				child.text = "Retry" if traffic_hud_narrow else defaults[0]
			elif child == next_button and not child.text.begins_with("Continue"):
				child.text = "Next map" if traffic_hud_narrow else defaults[0]
	var order: = 0
	for child in traffic_action_order:
		if child.get_parent() == actions:
			actions.move_child(child, order)
			order += 1
	traffic_extra_actions.visible = split_actions
	update_hud()

func make_ui() -> void :
	super.make_ui()
	if is_instance_valid(district):
		district.trim_hud(hud, score, status)
	if is_instance_valid(readout):
		readout.mount(hud)
	if responsive_traffic_hud():
		_prepare_traffic_hud.call_deferred()

func make_room() -> void :
	make_lighting()
	camera.position = CAMERA_HOME
	camera.look_at(Vector3.ZERO)
	var env: = get_children().filter( func(n): return n is WorldEnvironment)[0] as WorldEnvironment
	env.environment.background_color = Color("#192c47")
	env.environment.ambient_light_color = Color("#beccea")
	env.environment.ambient_light_energy = 0.46
	var key: = get_children().filter( func(n): return n is DirectionalLight3D)[0] as DirectionalLight3D
	key.light_color = Color("#ffdbb5")
	key.light_energy = 0.87
	static_box(Vector3(0, - 0.3, 0), Vector3(16, 0.6, 9), TILE)
	Art.box(self, Vector3(0, 0.019, 0), Vector3(15.6, 0.03, 1.68), ROAD)
	Art.box(self, Vector3(3.65, 0.019, -2.45), Vector3(8.3, 0.03, 1.67), ROAD)
	var branch: = Art.box(self, (JUNCTION + RECEIVER) * 0.5 + Vector3(0, 0.019, 0), Vector3(JUNCTION.distance_to(RECEIVER), 0.03, 1.57), ROAD)
	branch.rotation.y = atan2(JUNCTION.z - RECEIVER.z, RECEIVER.x - JUNCTION.x)
	for x in range(-7, 8):
		for z in [ - 0.84, 0.84]:
			if z > 0 or x < 0:
				Art.box(self, Vector3(x, 0.043, z), Vector3(0.72, 0.03, 0.038), GOLD)
	for z in [-4.46, 4.46]:
		static_box(Vector3(0, 0.21, z), Vector3(16, 0.43, 0.23), Color("#414c68"))
	for x in [-7.94, 7.94]:
		static_box(Vector3(x, 0.21, 0), Vector3(0.24, 0.43, 9), Color("#414c68"))
	for i in range(6):
		var x: = -6.6 + i * 2.6
		var h: = 1.2 + (i % 3) * 0.42
		Art.box(self, Vector3(x, h * 0.5, -3.8), Vector3(1.34, h, 0.77), Color("#434e76").lerp(Color("#835879"), float(i % 4) / 4.0))
		Art.box(self, Vector3(x, h + 0.06, -3.8), Vector3(1.48, 0.12, 0.9), Color("#bb7c79"))
		for row in range(2):
			for col in [-1, 1]:
				Art.box(self, Vector3(x + 0.28 * col, 0.54 + row * 0.43, -3.405), Vector3(0.24, 0.22, 0.025), GOLD if (i + row + col) % 3 == 0 else Color("#79c9d3"))
	for i in range(6):
		Art.box(self, Vector3(-6.75, 0.048, - 0.65 + i * 0.26), Vector3(0.6, 0.028, 0.13), Color("#f4e2ce"))
	for z in [2.65, 3.45]:
		Art.box(self, Vector3(0, 0.045, z), Vector3(15.4, 0.04, 0.045), Color("#d8b9ac"), 0.5)
	for i in range(18):
		Art.box(self, Vector3(-7.55 + i * 0.87, 0.025, 3.05), Vector3(0.1, 0.03, 0.99), Color("#45425a"))
	tram = Node3D.new()
	add_child(tram)
	Art.box(tram, Vector3(0, 0.46, 0), Vector3(2.25, 0.81, 0.66), Color("#8c3e58"))
	Art.box(tram, Vector3(0, 0.9, 0), Vector3(2.32, 0.12, 0.69), Color("#d99b5b"))
	for i in range(4):
		Art.box(tram, Vector3( - 0.8 + i * 0.54, 0.58, 0.342), Vector3(0.37, 0.28, 0.025), Color("#e7aa68"))
	Art.cylinder(self, SWITCH_SPOT + Vector3(0, 0.38, 0), 0.19, 0.76, Color("#404861"))
	signal_lamp = Art.oval(self, SWITCH_SPOT + Vector3(0, 0.83, 0), Vector3(0.37, 0.3, 0.37), OFF_COLOR)
	signal_material = signal_lamp.material_override as StandardMaterial3D
	track_arm = Art.box(self, JUNCTION + Vector3(0.26, 0.13, 0), Vector3(1, 0.18, 0.15), OFF_COLOR, 0.35)
	Art.cylinder(self, JUNCTION + Vector3(0, 0.07, 0), 0.37, 0.14, Color("#8c93aa"))
	Art.cylinder(self, RECEIVER + Vector3(0, 0.05, 0), 0.59, 0.1, Color("#343750"))
	Art.cylinder(self, RECEIVER + Vector3(0, 0.02, 0), 0.7, 0.04, Color("#b6978d"))
	for i in range(1, 9):
		var heading: = (RECEIVER - JUNCTION).normalized()
		var edge: = Vector3( - heading.z, 0, heading.x) * 0.68
		var p: = JUNCTION.lerp(RECEIVER, float(i) / 9.0) + edge + Vector3.UP * 0.055
		var lamp: = Art.oval(self, p, Vector3(0.19, 0.09, 0.19), Color("#5b6076"), 0.2)
		path_lamps.append(lamp)
	add_child(show_fx)
	replay_ball = Art.oval(self, Vector3.ZERO, Vector3(0.64, 0.64, 0.64), Color("#a7f2e8"), 0.2, 0.5)
	replay_ball.hide()
	Art.cylinder(self, TRAFFIC_CORE + Vector3(0, - 0.64, 0), 0.53, 0.2, Color("#3b3e58"))
	core = Art.oval(self, TRAFFIC_CORE, Vector3(0.55, 0.78, 0.55), GOLD, 0.28, 0.8)
	make_player()
	setup_contact_effect()
	district = DistrictSet.new()
	add_child(district)
	district.street(tram)
	make_street_cast()
	readout = Readout.new()
	add_child(readout)
	readout.build(JUNCTION, RECEIVER)

const Penny = preload("res://game/penny_actor.gd")
const CrowdPig = preload("res://game/cafe_npc.gd")
const STREET_DATUM: = 0.037
var penny: Node3D
var street_cast: Array[Node3D] = []
const TrafficImpact = preload("res://game/kick_impact.gd")
var street_impact: Node3D
var pending_contact: = false
var contact_live: = false
var contact_time: = 0.0
var strike_dir: = Vector3.ZERO
var sampled_traffic_contact: = -1.0
var boot_gap: = -1.0
var support_at_start: = Vector3.ZERO
var support_drift: = 0.0
var contact_count: = 0

func polished_contact() -> bool:
	return false

func setup_contact_effect() -> void :
	if not polished_contact(): return
	street_impact = TrafficImpact.new()
	add_child(street_impact)
	street_impact.setup(camera)

func clear_staged_contact() -> void :
	pending_contact = false
	contact_live = false
	contact_time = 0.0
	sampled_traffic_contact = -1.0
	boot_gap = -1.0
	support_drift = 0.0
	contact_count = 0
	if is_instance_valid(street_impact): street_impact.reset()

func wind_traffic_kick() -> void :
	var direction: = ball.position - player.position
	direction.y = 0.0
	if direction.length() > 1.46 or direction.length() < 0.23 or ball.linear_velocity.length() > 1.4:
		status.text = "Stand behind the resting cargo, then kick."
		return
	pending_contact = true
	contact_live = true
	contact_time = 0.0
	support_drift = 0.0
	strike_dir = direction.normalized()
	pig.rotation.y = atan2(strike_dir.x, strike_dir.z)
	has_goal = false
	penny.begin_contact_pose(ball.position, strike_dir, 0.34)
	penny.sample_contact_pose(0.0)
	support_at_start = penny.planted_sole()
	status.text = "Penny winds up."

func tick_traffic_kick(delta: float) -> void :
	if not contact_live: return
	contact_time += delta
	if pending_contact and contact_time >= penny.CONTACT_FRAME - 1e-06:
		penny.sample_contact_pose(penny.CONTACT_FRAME)
		sampled_traffic_contact = penny.CONTACT_FRAME
		boot_gap = absf(penny.kick_tip().distance_to(ball.position) - 0.34)
		support_drift = maxf(support_drift, support_at_start.distance_to(penny.planted_sole()))
		pending_contact = false
		contact_count += 1
		release_polished_cargo()
	elif pending_contact:
		penny.sample_contact_pose(contact_time)
		support_drift = maxf(support_drift, support_at_start.distance_to(penny.planted_sole()))
	else:
		penny.sample_contact_pose(contact_time)
		if contact_time >= penny.clips.get_animation(&"Kick").length - 1e-06:
			contact_live = false
			penny.end_contact_pose()

func release_polished_cargo() -> void :
	ball.apply_central_impulse(strike_dir * 16.0)
	kicks += 1
	return_pending = true
	ball_return = 0.0
	street_reaction(CrowdPig.Cue.WATCH, ball.position)
	trace.clear()
	redirect_sample = -1
	trace.append(ball.position)
	trace_clock = 0.0
	street_impact.hit(ball.position - strike_dir * 0.34, strike_dir)
	show_fx.fire(ball.position, 8, 1.12)
	play_sound(0)
	status.text = "Cargo rolling."

func street_follow(at: Vector3) -> void :
	for npc in street_cast:
		if npc.cue == CrowdPig.Cue.WATCH: npc.face(at)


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
	penny = Penny.new()
	pig.add_child(penny)
	penny.position.y = STREET_DATUM - SPAWN.y

func make_street_cast() -> void :

	for i in range(3):
		var npc: = CrowdPig.new()
		npc.name = ["StationClerk", "StreetVendor", "Commuter"][i]
		add_child(npc)
		npc.position = [Vector3(-5.6, STREET_DATUM, -2.72), Vector3(-3.0, STREET_DATUM, 1.57), Vector3(5.32, STREET_DATUM, 1.56)][i]
		npc.scale = Vector3.ONE * [0.9, 1.05, 0.84][i]
		npc.build(district, i + 1, false, false)
		street_cast.append(npc)

func street_reaction(cue: int, at: Vector3) -> void :
	for npc in street_cast:
		npc.react(cue, at)

func advance_player(delta: float) -> void :
	if pending_contact:
		player.velocity = Vector3.ZERO
		elapsed += delta
	else:
		super.advance_player(delta)

	pig.position.y = 0.0
	penny.position.y = STREET_DATUM - player.position.y
	if contact_live: tick_traffic_kick(delta)
	else: penny.tick(delta, Vector2(player.get_real_velocity().x, player.get_real_velocity().z).length())
	if is_instance_valid(street_impact): street_impact.tick(delta, false)
	for npc in street_cast:
		npc.animate(delta)

func make_audio() -> void :
	super.make_audio()
	sounds.append(stinger([180.0, 340.0, 510.0], 0.079))
	sounds.append(stinger([330.0, 495.0, 740.0], 0.12))
	sounds.append(stinger([440.0, 554.4, 659.3, 880.0], 0.145))

func stinger(notes: Array[float], step: float) -> AudioStreamWAV:
	var wav: = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 22050
	var total: = int((step * (notes.size() - 1) + 0.34) * 22050)
	var buffer: = PackedByteArray()
	buffer.resize(total * 2)
	for i in range(total):
		var wave: = 0.0
		for j in range(notes.size()):
			var t: = float(i) / 22050.0 - j * step
			if t >= 0.0 and t < 0.34:
				wave += (sin(TAU * notes[j] * t) + sin(TAU * notes[j] * 2.0 * t) * 0.23) * minf(t / 0.013, 1.0) * pow(1.0 - t / 0.34, 2)
		buffer.encode_s16(i * 2, int(clampf(wave * 0.31, -1.0, 1.0) * 32767))
	wav.data = buffer
	return wav

func add_stage_actions() -> void :
	redirect_button = Button.new()
	redirect_button.text = "Redirect  [E]"
	redirect_button.focus_mode = Control.FOCUS_NONE
	redirect_button.custom_minimum_size.y = 54
	redirect_button.pressed.connect(toggle_switch)
	actions.add_child(redirect_button)
	actions.move_child(redirect_button, 1)
	var back: = Button.new()
	back.text = "Coffee"
	back.focus_mode = Control.FOCUS_NONE
	back.custom_minimum_size.y = 54
	back.pressed.connect( func(): get_tree().change_scene_to_file("res://main.tscn"))
	actions.add_child(back)
	actions.move_child(back, 3)
	replay_button = Button.new()
	replay_button.text = "Watch replay"
	replay_button.focus_mode = Control.FOCUS_NONE
	replay_button.custom_minimum_size.y = 54
	replay_button.hide()
	replay_button.pressed.connect(begin_replay)
	actions.add_child(replay_button)
	actions.move_child(replay_button, 4)
	motion_button = Button.new()
	motion_button.text = "Camera: on"
	motion_button.focus_mode = Control.FOCUS_NONE
	motion_button.custom_minimum_size.y = 54
	motion_button.pressed.connect( func():
		reduced_motion = not reduced_motion
		motion_button.text = "Camera: off" if reduced_motion else "Camera: on"
		if reduced_motion:
			camera.position = CAMERA_HOME
			camera.size = 19.8
			camera.look_at(Vector3.ZERO))
	actions.add_child(motion_button)
	actions.move_child(motion_button, 5)
	next_button = Button.new()
	next_button.text = "Next: Warehouse"
	next_button.focus_mode = Control.FOCUS_NONE
	next_button.custom_minimum_size.y = 54
	next_button.hide()
	actions.add_child(next_button)
	actions.move_child(next_button, 4)
	next_button.pressed.connect(open_warehouse)

func open_warehouse() -> void :
	if complete or progress.traffic_cleared:
		get_tree().change_scene_to_file("res://warehouse.tscn")


func returned_ball() -> void :
	if is_instance_valid(ball):
		remove_child(ball)
		ball.queue_free()
	spawn_ball()
	return_pending = false
	ball_return = 0.0
	routed = false
	approach = false
	blocked_clock = 0.0
	lane_passed = 0
	readout.present(Readout.Cue.SELECTED if switch_on else Readout.Cue.NONE)

func restart() -> void :
	clear_staged_contact()
	player.position = SPAWN
	pig.rotation.y = 0.91
	pig.position.y = 0.0
	penny.position.y = STREET_DATUM - player.position.y
	penny.reset_pose()
	for npc in street_cast:
		npc.reset()
	has_goal = false
	kicks = 0
	unlocked = false
	complete = false
	core.visible = false
	returned_after_block = false
	show_ended = false
	replay_clock = -1.0
	trace.clear()
	redirect_sample = -1
	core_look = 0.0
	route_look = 0.0
	replay_ball.hide()
	replay_button.hide()
	replay_button.disabled = false
	replay_button.text = "Watch replay"
	show_fx.reset()
	camera.position = CAMERA_HOME
	camera.size = 19.8
	camera.look_at(Vector3.ZERO)
	switch_on = false
	track_arm.rotation.y = 0.0
	paint_signal()
	returned_ball()
	status.text = "Penny: route the cargo sphere to the receiver."
	update_hud()

func paint_signal() -> void :
	signal_material.albedo_color = ON_COLOR if switch_on else OFF_COLOR
	signal_material.emission_enabled = switch_on
	signal_material.emission = ON_COLOR
	signal_material.emission_energy_multiplier = 0.45

func toggle_switch() -> void :
	if unlocked or complete or contact_live:
		return
	if Vector2(player.position.x - SWITCH_SPOT.x, player.position.z - SWITCH_SPOT.z).length() > 0.92:
		status.text = "Penny needs to be near the junction control."
		return
	switch_on = not switch_on
	var facing: = SWITCH_SPOT - player.position
	if Vector2(facing.x, facing.z).length_squared() > 0.01:
		pig.rotation.y = atan2(facing.x, facing.z)
	penny.action(&"Redirect", 0.72)
	paint_signal()
	if not routed and blocked_clock <= 0.0:
		readout.present(Readout.Cue.SELECTED if switch_on else Readout.Cue.NONE)
	if switch_on:
		show_fx.fire(SWITCH_SPOT + Vector3.UP * 0.58, 7, 1.65)
	play_sound(1)
	status.text = "Junction redirected." if switch_on else "Junction returned to straight through."

func kick() -> void :
	if polished_contact():
		if not complete and not unlocked and not contact_live and blocked_clock <= 0:
			wind_traffic_kick()
		return
	var previous: = kicks
	var shot: = ball.position - player.position
	super.kick()
	if kicks != previous:
		pig.rotation.y = atan2(shot.x, shot.z)
		penny.action(&"Kick", 0.47, 0.175)
		street_reaction(CrowdPig.Cue.WATCH, ball.position)
		trace.clear()
		redirect_sample = -1
		trace.append(ball.position)
		trace_clock = 0.0
		show_fx.fire(ball.position, 8, 1.35)

func begin_replay() -> void :
	if not complete or trace.size() < 2:
		return
	replay_clock = 0.0
	replay_pop = false
	replay_ball.position = trace[0]
	replay_ball.show()
	replay_button.text = "Replay playing"
	replay_button.disabled = true

func finish_replay() -> void :
	replay_clock = -1.0
	replay_ball.hide()
	replay_button.text = "Watch replay"
	replay_button.disabled = false

func update_show(delta: float) -> void :
	show_fx.tick(delta)
	if replay_clock >= 0:
		replay_clock += delta * 0.78
		var sample_position: = replay_clock / REPLAY_FRAME
		var index: = mini(int(sample_position), trace.size() - 1)
		replay_ball.position = trace[index].lerp(trace[mini(index + 1, trace.size() - 1)], fposmod(sample_position, 1.0))
		if index == trace.size() - 1 and not replay_pop:
			replay_pop = true
			show_fx.fire(RECEIVER + Vector3.UP * 0.29, 22, 2.15, true)
			play_sound(4)
		if sample_position > trace.size() + 21:
			finish_replay()
	route_look = maxf(0.0, route_look - delta)
	core_look = maxf(0.0, core_look - delta)
	var camera_goal: = CAMERA_HOME
	var aim: = Vector3.ZERO
	var desired_size: = 13.8 if not reduced_motion else 19.8
	if not reduced_motion:
		if core_look > 0.0:
			aim = Vector3(2.0, 0, -1.05)
			camera_goal += aim
			desired_size = 13.7
		elif replay_clock >= 0 or route_look > 0:
			var actor: = replay_ball.position if replay_clock >= 0 else ball.position
			aim = Vector3(clampf(actor.x * 0.38, -1.6, 1.8), 0, clampf(actor.z * 0.45, -1.2, 0.5))
			camera_goal += aim
			desired_size = 13.8
	camera.position = camera.position.lerp(camera_goal, minf(delta * 5, 1))
	camera.size = lerpf(camera.size, desired_size, minf(delta * 5, 1))
	camera.look_at(camera.position - CAMERA_HOME)
	var shown_count: = lane_passed
	if replay_clock >= 0:
		shown_count = 0
		if redirect_sample >= 0 and int(replay_clock / REPLAY_FRAME) >= redirect_sample:
			shown_count = branch_progress(replay_ball.position)
	for i in range(path_lamps.size()):
		var mat: = path_lamps[i].material_override as StandardMaterial3D
		var alive: = i < shown_count
		mat.albedo_color = TEAL if alive else OFF_COLOR
		mat.emission_enabled = alive
		mat.emission = TEAL
		mat.emission_energy_multiplier = 0.95


func branch_progress(at: Vector3) -> int:

	var branch: = RECEIVER - JUNCTION
	var flat: = Vector3(at.x, 0, at.z) - JUNCTION
	var along: = flat.dot(branch) / branch.length_squared()
	return clampi(int(floor(along * 9.0)), 0, path_lamps.size())

func update_hud() -> void :
	next_button.visible = complete or progress.traffic_cleared
	var best: = ("   /   BEST %d" % progress.traffic_best) if progress.traffic_best > 0 else ""
	var new_label: = "02  TRAFFIC TANGLE\nPENNY   /   %d KICKS%s" % [kicks, best]
	if new_label != label_text:
		label_text = new_label
		score.text = label_text

func _physics_process(delta: float) -> void :
	if reset_queued or Input.is_action_just_pressed("restart"):
		reset_queued = false
		restart()
	advance_player(delta)
	tram.position = Vector3(sin(elapsed * 0.48) * 6.3, 0, 3.03)
	track_arm.rotation.y = lerp_angle(track_arm.rotation.y, 0.48 if switch_on else 0.0, minf(delta * 12, 1.0))
	kick_button.disabled = complete or unlocked or blocked_clock > 0 or contact_live
	redirect_button.disabled = complete or unlocked
	if Input.is_action_just_pressed("kick") and not kick_button.disabled:
		kick()
	if Input.is_action_just_pressed("redirect"):
		toggle_switch()
	if not unlocked:
		if polished_contact() and ball.linear_velocity.length() > 0.25: street_follow(ball.position)
		if not trace.is_empty() and trace.size() < 300:
			trace_clock += delta
			if trace_clock >= REPLAY_FRAME:
				trace_clock -= REPLAY_FRAME
				trace.append(ball.position)
		step_route(delta)
	else:
		core.position.y = TRAFFIC_CORE.y + sin(elapsed * 4) * 0.12
		if not complete and player.position.distance_to(TRAFFIC_CORE) < 0.61:
			complete = true
			penny.action(&"Celebrate", 1.08)
			street_reaction(CrowdPig.Cue.CHEER, TRAFFIC_CORE)
			readout.present(Readout.Cue.CLEARED)
			core_look = 0.8
			if not show_ended:
				show_ended = true
				show_fx.fire(TRAFFIC_CORE, 30, 2.65, true)
			replay_button.visible = trace.size() > 1
			play_sound(5)
			core.visible = false
			var saved: = record_traffic_clear()
			status.text = "Traffic Tangle cleared!" if saved == OK else "Traffic Tangle cleared. Progress could not be saved."
	update_hud()
	update_show(delta)

func step_route(delta: float) -> void :
	if blocked_clock > 0.0:
		blocked_clock -= delta
		if blocked_clock <= 0.0:
			returned_after_block = true
			returned_ball()
			status.text = "Cargo returned. Try a different route."
		return
	if kicks > 0 and ball.position.x < JUNCTION.x - 0.5:
		approach = true
	if approach and not routed and ball.position.x >= JUNCTION.x - 0.24 and ball.position.x < JUNCTION.x + 0.26 and absf(ball.position.z) < 0.48 and ball.linear_velocity.x > 1.3:
		approach = false
		if not switch_on:
			ball.linear_velocity *= 0.14
			blocked_clock = 1.1
			street_reaction(CrowdPig.Cue.MISS, JUNCTION)
			readout.present(Readout.Cue.BLOCKED)
			status.text = "The straight track is closed."
			return
		var aim: = Vector3(RECEIVER.x - ball.position.x, 0, RECEIVER.z - ball.position.z).normalized()
		var speed: = maxf(5.9, ball.linear_velocity.length())
		ball.apply_central_impulse((aim * speed - Vector3(ball.linear_velocity.x, 0, ball.linear_velocity.z)) * ball.mass)
		ball.angular_velocity = Vector3.UP.cross(aim * speed) / 0.35
		routed = true
		redirect_sample = trace.size()
		readout.present(Readout.Cue.ROUTED)
		route_look = 2.0
		show_fx.fire(JUNCTION + Vector3.UP * 0.2, 14, 2.1, true)
		status.text = "Cargo on the branch track."
		play_sound(3)
	if routed:
		lane_passed = maxi(lane_passed, branch_progress(ball.position))
	var ball_xz: = Vector2(ball.position.x, ball.position.z)
	if routed and ball_xz.distance_to(Vector2(RECEIVER.x, RECEIVER.z)) < 0.57:
		unlocked = true
		lane_passed = path_lamps.size()
		readout.present(Readout.Cue.DOCKED)
		trace.append(ball.position)
		core_look = 1.14
		show_fx.fire(RECEIVER + Vector3.UP * 0.23, 26, 2.35, true)
		ball.linear_velocity = Vector3.ZERO
		ball.angular_velocity = Vector3.ZERO
		core.visible = true
		status.text = dispatch_ready_text()
		play_sound(4)
		return
	if return_pending and ball.linear_velocity.length() < 0.42:
		ball_return += delta
		if ball_return > 1.8:
			returned_ball()
			status.text = "Cargo returned. Adjust your angle and try again."
	else:
		ball_return = 0.0


func record_traffic_clear() -> Error:
	return progress.record_traffic(kicks) if not "--test" in OS.get_cmdline_user_args() else OK

func dispatch_ready_text() -> String:
	return "Receiver online. Recover the core."
