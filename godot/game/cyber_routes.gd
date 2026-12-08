extends "res://game/cyber_contact.gd"

const Ledger = preload("res://game/chapter_progress.gd")
const RELAY_WINDOW: = 3.2
const TERMINAL_REACH: = 1.12
const AISLE: = Color("#212f47")
const AMBER: = Color("#e6b879")
@export var map_number: = 2
var ledger: RefCounted
var allowed: = false
var pass_saved: = false
var save_block: = false
var relay_window: = 0.0
var reset_count: = 0
var clock: = 0.0
var nodes_at: Array[Vector3] = []
var rails: Array[MeshInstance3D] = []
var status_marks: Array[Label3D] = []
var receiver_mark: Label3D
var pickup: = Vector3.ZERO
var docking: = Vector3.ZERO
var bot: Node3D
var bot_mark: Label3D
var puck: RigidBody3D
var target: = Vector3.ZERO
var last_dock: = Vector3.ZERO
var travelling: = false
var act_time: = 0.0
var delivered_legs: = 0
var rejected_early: = 0
var wrong_terminal: = 0
var redispatched: = 0
var master: PanelContainer
var mark_this_run: = false

func _ready() -> void :
	ledger = Ledger.new()
	allowed = ledger.open() == OK and ledger.can_enter("cyber", map_number)
	setup_input()
	make_room()
	make_ui()
	if map_number == 3:
		get_viewport().size_changed.connect(fit_arcade_camera)
		fit_arcade_camera()
	make_audio()
	restart()
	if not allowed:
		if is_instance_valid(master): master.hide()
		status.text = "Finish the previous Cyber map first."
		kick_button.disabled = true

func fit_arcade_camera() -> void :
	var extent: = get_viewport().get_visible_rect().size

	camera.size = maxf(13.45, 15.8 / maxf(0.45, extent.x / maxf(extent.y, 1.0)))

func sign_here(word: String, at: Vector3, size: = 0.0067) -> Label3D:
	var l: = Label3D.new()
	l.text = word
	l.font_size = 44
	l.pixel_size = size
	l.outline_size = 5
	l.modulate = Color("#cde2fd")
	add_child(l)
	l.position = at
	return l

func rail(a: Vector3, b: Vector3, width: float, tint: Color) -> MeshInstance3D:
	var d: = b - a
	var block: = Art.box(self, (a + b) * 0.5 + Vector3.UP * 0.046, Vector3(d.length(), 0.065, width), tint)
	block.rotation.y = atan2( - d.z, d.x)
	return block

func make_room() -> void :
	make_lighting()
	var env: = get_children().filter( func(n): return n is WorldEnvironment)[0] as WorldEnvironment
	env.environment.background_color = Color("#151d3a")
	env.environment.ambient_light_color = Color("#bdccfc")
	env.environment.ambient_light_energy = 0.56
	camera.position = Vector3(0, 11.9, 15)
	camera.size = 13.45
	camera.look_at(Vector3.ZERO)
	static_box(Vector3(0, - 0.28, 0), Vector3(14, 0.56, 7.48), AISLE)
	for z in [-3.72, 3.72]:
		static_box(Vector3(0, 0.22, z), Vector3(14, 0.44, 0.14), AISLE.lightened(0.22))
	for x in [-7.02, 7.02]:
		static_box(Vector3(x, 0.22, 0), Vector3(0.14, 0.44, 7.48), AISLE.lightened(0.22))
	for i in range(12):
		for j in range(6):
			var tone: = Color("#333e5d").lightened(float((i + j * 3) % 5) * 0.045)
			Art.box(self, Vector3(-6.36 + i * 1.16, 0.019, -3.06 + j * 1.22), Vector3(1.12, 0.039, 1.17), tone)
	if map_number == 2:
		nodes_at = [Vector3(-4.64, 0, - 0.89), Vector3(3.03, 0, 1.56)]
		pickup = Vector3(5.18, 0.66, -1.88)
		bot = Node3D.new()
		add_child(bot)
		Art.oval(bot, Vector3(0, 0.49, 0), Vector3(0.39, 0.23, 0.31), Color("#b78670"), 0.42)
		Art.box(bot, Vector3(0, 0.52, 0.294), Vector3(0.26, 0.091, 0.029), AMBER, 0.45)
		bot_mark = sign_here("PATROL", Vector3.ZERO, 0.0055)
		rail(Vector3(0, 0, -3.3), Vector3(0, 0, 3.3), 0.55, Color("#765069"))
		sign_here("SERVER LOOP", Vector3(-2.34, 1.83, -3.38), 0.011)
		for i in range(5):
			var p: = Vector3(-5.44 + i * 2.54, 1.03, -3.24)
			Art.box(self, p, Vector3(1.06, 2.06, 0.67), AISLE)
			for j in range(3):
				Art.box(self, p + Vector3(0, - 0.59 + j * 0.43, 0.35), Vector3(0.66, 0.1, 0.034), Color("#736d9a"))
	else:
		nodes_at = [Vector3(-4.56, 0, -1.69), Vector3(-1.39, 0, 1.73), Vector3(2.33, 0, -1.34)]
		docking = Vector3(5.04, 0, 1.66)
		pickup = Vector3(5.13, 0.67, -1.94)
		sign_here("ARCADE BLACKOUT", Vector3(0.07, 1.75, -3.27), 0.011)
		for i in range(6):
			var p: = Vector3(-5.62 + i * 2.17, 0.69, -3.25)
			Art.box(self, p, Vector3(1.0, 1.37, 0.66), Color("#4c3d72"))
			Art.box(self, p + Vector3(0, 0.3, 0.35), Vector3(0.66, 0.38, 0.05), AISLE)
			Art.box(self, p + Vector3(0, - 0.14, 0.41), Vector3(0.83, 0.06, 0.15), Color("#997fba"))
		Art.cylinder(self, docking + Vector3.UP * 0.065, 0.47, 0.11, Color("#626484"))
		receiver_mark = sign_here("RECEIVER", docking + Vector3.UP * 0.56, 0.0058)
	for i in range(nodes_at.size()):
		var p: = nodes_at[i]
		Art.cylinder(self, p + Vector3.UP * 0.066, 0.44, 0.11, AISLE)
		Art.box(self, p + Vector3.UP * 0.47, Vector3(0.66, 0.83, 0.56), Color("#4b507d"))
		console_lamps.append(Art.box(self, p + Vector3(0, 0.66, 0.294), Vector3(0.43, 0.18, 0.037), OFF))
		status_marks.append(sign_here("", p + Vector3.UP * 1.11))
		if i < nodes_at.size() - 1 or map_number == 3:
			var next: = nodes_at[i + 1] if i < nodes_at.size() - 1 else docking
			rails.append(rail(p, next, 0.24, OFF))
	Art.cylinder(self, pickup - Vector3.UP * 0.47, 0.56, 0.36, AISLE)
	sign_here("RELAY PASS" if map_number == 2 else "CORE CABINET", pickup + Vector3(0, 0.72, - 0.16), 0.0064)
	core = Art.oval(self, pickup, Vector3(0.26, 0.32, 0.24), GOLD, 0.25, 0.46)
	if map_number == 2:
		core.mesh = BoxMesh.new()
		(core.mesh as BoxMesh).size = Vector3(0.31, 0.36, 0.17)
		core.scale = Vector3.ONE
	add_child(fx)
	make_player()

func responsive_cyber_hud() -> bool:
	return true

func make_ui() -> void :
	super.make_ui()
	next_button.text = "Next: Arcade Blackout" if map_number == 2 else "Next: Soundcheck"
	if map_number == 3:
		master = preload("res://game/expert_route_card.gd").new()
		master.mount(self, [kick_button], ["Activate"], "Soundcheck")

func add_stage_actions() -> void :
	kick_button.text = "Activate [E]"
	next_button = Button.new()
	next_button.custom_minimum_size.y = 52
	next_button.focus_mode = Control.FOCUS_NONE
	next_button.pressed.connect(open_festival)
	actions.add_child(next_button)

func refresh() -> void :
	for i in range(console_lamps.size()):
		var state: = "ON" if i < linked else "OFF"
		if map_number == 3 and i == linked: state = "WAIT" if travelling else "READY"
		paint(console_lamps[i], i < linked or state == "READY")
		status_marks[i].text = "%s  %s" % [["I", "II", "III"][i], state]
		if map_number == 3:
			status_marks[i].modulate = Color("#a2ead7") if state == "READY" else (AMBER if state == "WAIT" else Color("#dde1f4"))
	if map_number == 3:
		receiver_mark.text = "CELL DOCKED" if delivered_legs == nodes_at.size() else "RECEIVING" if travelling and linked == nodes_at.size() else "RECEIVER"
	for i in range(rails.size()):
		paint(rails[i], i < linked)

func restart() -> void :
	mark_this_run = false
	player.position = Vector3(-6.03, 0.6, 1.23)
	player.velocity = Vector3.ZERO
	pig.rotation.y = 0.78
	has_goal = false
	linked = 0
	run_seconds = 0.0
	reset_count = 0
	rejected_early = 0
	wrong_terminal = 0
	redispatched = 0
	delivered_legs = 0
	travelling = false
	relay_window = 0.0
	clock = 0.0
	complete = false
	unlocked = false
	pass_saved = false
	save_block = false
	if is_instance_valid(puck):
		remove_child(puck)
		puck.queue_free()
	puck = null
	core.hide()
	refresh()
	fx.reset()
	reset_glitch()
	status.text = "Activate I then II. Cross while the patrol is elsewhere and before the link expires." if map_number == 2 else "Start at I. Follow the power cell. Each console waits for the cell to arrive."
	update_hud()

func kick() -> void :
	if complete or unlocked:
		return
	var near_id: = -1
	var best: = TERMINAL_REACH
	for i in range(nodes_at.size()):
		var gap: = Vector2(nodes_at[i].x - player.position.x, nodes_at[i].z - player.position.z).length()
		if gap < best:
			near_id = i
			best = gap
	if near_id != linked:
		if map_number == 3 and near_id >= 0: wrong_terminal += 1
		status.text = "Reach the next numbered terminal." if near_id >= 0 else "Stand near a terminal."
		return
	if travelling:
		rejected_early += 1
		status.text = "Wait for the power cell to dock here."
		return
	if map_number == 2 and linked == 1 and relay_window <= 0.0:
		status.text = "Renew terminal I before linking II."
		return
	linked += 1
	cue_actual_link(nodes_at[near_id])
	refresh()
	fx.fire(nodes_at[near_id] + Vector3.UP * 0.36, 8, 0.98)
	play_sound(1)
	if map_number == 2:
		if linked == 1:
			relay_window = RELAY_WINDOW
			status.text = "Relay I live. Cross to II before the window closes."
		else:
			open_pickup()
	else:
		send_cell(nodes_at[near_id], nodes_at[linked] if linked < nodes_at.size() else docking)
		refresh()
		status.text = "Cell moving to %s. Wait for it to dock." % (["I", "II", "III"][linked] if linked < nodes_at.size() else "the receiver")

func send_cell(from: Vector3, to: Vector3) -> void :
	if not is_instance_valid(puck):
		puck = RigidBody3D.new()
		puck.mass = 0.8
		puck.gravity_scale = 0.0
		puck.axis_lock_linear_y = true
		puck.linear_damp = 0.0
		puck.linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
		puck.collision_layer = 4
		puck.collision_mask = 1
		add_child(puck)
		var hull: = SphereShape3D.new()
		hull.radius = 0.22
		collider(puck, hull)
		Art.oval(puck, Vector3.ZERO, Vector3.ONE * 0.22, Color("#5dc7e8"), 0.43, 0.59)
	puck.position = from + Vector3.UP * 0.25
	puck.linear_velocity = (to - from).normalized() * 2.4
	target = to + Vector3.UP * 0.25
	last_dock = from
	travelling = true
	act_time = 0.0

func open_pickup() -> void :
	unlocked = true
	relay_window = 0.0
	core.show()
	fx.fire(pickup, 14, 1.37)
	play_sound(2)
	status.text = "Server relay restored. Take the pass." if map_number == 2 else "Cell received. Collect the Cyber core."

func expire_link(reason: String) -> void :
	cue_link_lost()
	linked = 0
	relay_window = 0.0
	reset_count += 1
	refresh()
	status.text = reason

func _physics_process(delta: float) -> void :
	if not allowed:
		return
	if reset_queued or Input.is_action_just_pressed("restart"):
		reset_queued = false
		restart()
	if complete:
		return
	advance_player(delta)
	clock += delta
	kick_button.disabled = unlocked
	if Input.is_action_just_pressed("activate_console"):
		kick()
	fx.tick(delta)
	if map_number == 2:
		bot.position = Vector3(0, 0, 2.67 * sin(clock * TAU / 4.28))
		bot_mark.position = bot.position + Vector3.UP * 0.99
		if linked == 1 and not unlocked:
			relay_window = maxf(0.0, relay_window - delta)
			var at: = Vector2(player.position.x, player.position.z)
			var patrol: = Vector2(bot.position.x, bot.position.z)
			if at.distance_to(patrol) < 0.72:
				expire_link("The service bot interrupted the signal. Return to I and cross away from its path.")
			elif relay_window <= 0.0:
				expire_link("Relay window expired. Refresh I and try the crossing again.")
	elif travelling:
		act_time += delta
		if puck.position.distance_to(target) < 0.31:
			travelling = false
			puck.linear_velocity = Vector3.ZERO
			delivered_legs += 1
			refresh()
			fx.fire(target, 8, 1.02)
			if delivered_legs == nodes_at.size():
				open_pickup()
			else:
				status.text = "Cell docked. Terminal %s is ready." % ["I", "II", "III"][linked]
		elif act_time > 3.9:

			redispatched += 1
			send_cell(last_dock, target - Vector3.UP * 0.25)
			status.text = "Cell re-dispatched from the previous console."
	if unlocked:
		core.rotate_y(delta * 1.8)
		if player.position.distance_to(pickup) < 0.61:
			if not save_block:
				var expert: = map_number == 3 and rejected_early == 0 and wrong_terminal == 0 and redispatched == 0
				var saved: Error = ledger.record_route_mastery("cyber") if expert else ledger.record_clear("cyber", map_number)
				if saved == OK:
					complete = true
					mark_this_run = expert
					pass_saved = true
					core.hide()
					glitch.action(&"Celebrate", 1.1)
					status.text = "Server pass saved. Arcade Blackout is open." if map_number == 2 else ("Cyber core and Clean Signal saved." if expert else "Cyber core saved. All three maps clear.")
				else:
					save_block = true
					status.text = "Pickup reached but could not save. Step away and retry."
		else:
			save_block = false
	update_hud()

func open_festival() -> void :
	if not pass_saved:
		return
	if map_number == 2 and ledger.can_enter("cyber", 3):
		get_tree().change_scene_to_file("res://arcade_blackout.tscn")
	elif map_number == 3 and ledger.can_enter("festival", 1):
		get_tree().change_scene_to_file("res://soundcheck.tscn")

func update_hud() -> void :
	if map_number == 2:
		var timing: = "%.1fs LEFT" % relay_window if linked == 1 else "READY" if not unlocked else "COMPLETE"
		score.text = ("04 · CYBER / 2 OF 3\nSERVER LOOP\n%d/2 RELAYS · %s" if cyber_hud_narrow else "04 · CYBER  /  2 OF 3\nSERVER LOOP  ·  %d/2 RELAYS  ·  %s") % [linked, timing]
	else:
		var state: = "CELL DOCKED" if unlocked else ("RECEIVER  ·  IN TRANSIT" if linked == nodes_at.size() else "TERMINAL %s  ·  %s" % [["I", "II", "III"][linked], "WAIT" if travelling else "READY"])
		score.text = ("04 · CYBER / 3 OF 3\nARCADE BLACKOUT\n%d/3 DOCKS · %s" if cyber_hud_narrow else "04 · CYBER  /  3 OF 3\nARCADE BLACKOUT  ·  %d/3 DOCKS\n%s") % [delivered_legs, state]
	next_button.visible = pass_saved
	if map_number == 3:
		var lost: = "Activated before docking." if rejected_early > 0 else ("Wrong terminal activated." if wrong_terminal > 0 else ("Cell had to relaunch." if redispatched > 0 else ""))
		var meter: = "%d/3 docks · %s" % [delivered_legs, "Cell moving" if travelling else "Terminal ready"]
		master.refresh("Clean Signal", "Activate I, II, III only when ready.", meter, lost, unlocked, pass_saved, ledger.clean_signal, mark_this_run)
