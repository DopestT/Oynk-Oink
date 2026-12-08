extends "res://game/warehouse_contact.gd"

const Ledger = preload("res://game/chapter_progress.gd")
const IRON: = Color("#373447")
const BRACE_COLOR: = Color("#547685")
const CRATE_COLOR: = Color("#b16e52")
const START_X: = -4.72
const RECEIVER_X: = 3.92
const READY_POSITION: = Vector3(-6.13, 0.6, 0)
@export var map_number: = 2
var ledger: RefCounted
var may_run: = false
var pause_save: = false
var visit_saved: = false
var crate_positions: Array[Vector3] = []
var brace_positions: Array[Vector3] = []
var is_brace: Array[bool] = []
var pieces: Array[StaticBody3D] = []
var loads: Array[RigidBody3D] = []
var lane_positions: Array[float] = []
var docked: Array[bool] = []
var start_times: Array[float] = []
var moving: Array[bool] = []
var dock_rims: Array[MeshInstance3D] = []
var cradle_words: Array[Label3D] = []
var cargo_skins: Array[Color] = [Color("#6bbddd"), Color("#e5aa51")]
var broken_support: = false
var failed_shots: = 0
var rack: RigidBody3D
var lift: Node3D
var rise: = -1.0
var destination: = Vector3.ZERO
var master: PanelContainer
var mark_this_run: = false

func _ready() -> void :
	ledger = Ledger.new()
	may_run = ledger.open() == OK and ledger.can_enter("warehouse", map_number)
	setup_input()
	make_room()
	make_ui()
	make_audio()
	restart()
	if not may_run:
		if is_instance_valid(master): master.hide()
		status.text = "Finish the previous Warehouse map first."
		kick_button.disabled = true
		smash_button.disabled = true

func billboard(word: String, p: Vector3, pixel: = 0.006) -> Label3D:
	var x: = Label3D.new()
	add_child(x)
	x.position = p
	x.pixel_size = pixel
	x.font_size = 46
	x.outline_size = 5
	x.modulate = Color("#ffe3ac")
	x.text = word
	return x

func wall(p: Vector3, size: Vector3, color: Color) -> StaticBody3D:
	var b: = StaticBody3D.new()
	add_child(b)
	b.collision_layer = 1
	b.position = p
	var hull: = BoxShape3D.new()
	hull.size = size
	collider(b, hull)
	Art.box(b, Vector3.ZERO, size, color)
	return b

func make_room() -> void :
	make_lighting()
	camera.position = Vector3(0, 12, 15)
	camera.size = 13.55
	camera.look_at(Vector3.ZERO)
	var env: = get_children().filter( func(n): return n is WorldEnvironment)[0] as WorldEnvironment
	env.environment.background_color = Color("#332a3c")
	env.environment.ambient_light_color = Color("#f3cfa7")
	env.environment.ambient_light_energy = 0.43
	wall(Vector3(0, - 0.27, 0), Vector3(14, 0.54, 7.4), FLOOR)
	for x in [-7.04, 7.04]:
		wall(Vector3(x, 0.23, 0), Vector3(0.15, 0.46, 7.42), IRON)
	for z in [-3.72, 3.72]:
		wall(Vector3(0, 0.23, z), Vector3(14, 0.46, 0.15), IRON)
	for i in range(12):
		for j in range(6):
			Art.box(self, Vector3(-6.37 + float(i) * 1.16, 0.019, -3.05 + float(j) * 1.22), Vector3(1.12, 0.038, 1.18), FLOOR.lightened(0.035 * ((i + j * 3) % 4)))
	if map_number == 2:
		crate_positions = [Vector3(-2.77, 0.52, 0), Vector3(0.05, 0.52, 0)]
		brace_positions = [Vector3(-1.72, 0.52, 1.4), Vector3(0.99, 0.52, -1.37)]
		lane_positions = [0.0]
		destination = Vector3(5.03, 0.65, 1.67)
		for p in [Vector3(-3.89, 0.35, 1.24), Vector3( - 0.83, 0.35, 1.03), Vector3(1.92, 0.35, 1.15), Vector3(-2.99, 0.35, -1.25), Vector3(0.08, 0.35, -1.22), Vector3(2.3, 0.35, -1.01)]:
			wall(p, Vector3(0.8, 0.72, 0.23), IRON)
		billboard("CRATE MAZE", Vector3(0.5, 1.84, -3.17), 0.01)
		billboard("KEEP SUPPORTS I & II", Vector3(0.43, 0.65, 2.82), 0.007)
		billboard("DISPATCH", destination + Vector3(0, 0.57, - 0.36))
	else:
		crate_positions = [Vector3(-1.34, 0.52, -1.47), Vector3(0.48, 0.52, 1.5)]
		lane_positions = [-1.47, 1.5]
		destination = Vector3(5.43, 0.67, 0.08)
		for x in [-3.49, -1.02, 1.46, 3.0]:
			Art.box(self, Vector3(x, 0.3, 0), Vector3(1.74, 0.61, 0.23), IRON)
		lift = Node3D.new()
		add_child(lift)
		Art.box(lift, Vector3.ZERO, Vector3(1.58, 0.23, 1.23), COPPER)
		Art.box(lift, Vector3(0, 0.128, 0), Vector3(1.35, 0.04, 0.96), IRON)
		for x in [ - 0.96, 0.96]:
			Art.box(self, Vector3(destination.x - 1.04 + x, 0.69, destination.z), Vector3(0.085, 1.38, 1.45), COPPER)
		billboard("FREIGHT LIFT", Vector3(3.85, 1.51, -3.16), 0.01)
		Art.cylinder(self, destination - Vector3.UP * 0.49, 0.55, 0.25, BRACE_COLOR)
		billboard("LOAD BOTH CRADLES", Vector3(-1.6, 1.34, -3.16), 0.007)
	for i in range(lane_positions.size()):
		var z: = lane_positions[i]
		Art.box(self, Vector3( - 0.21, 0.046, z), Vector3(9.95, 0.047, 1.09), IRON)
		for x in range(-5, 5):
			Art.box(self, Vector3(x, 0.067, z + 0.6), Vector3(0.6, 0.023, 0.061), GOLD)
		dock_rims.append(Art.cylinder(self, Vector3(RECEIVER_X, 0.078, z), 0.55, 0.055, cargo_skins[i]))
		cradle_words.append(billboard(["A", "B"][i], Vector3(RECEIVER_X, 0.71, z + (0.74 if i == 0 else - 0.74)), 0.007))
		loads.append(null)
		docked.append(false)
		moving.append(false)
		start_times.append(0.0)
	core = Art.oval(self, destination, Vector3(0.23, 0.3, 0.23), GOLD, 0.21, 0.62)
	if map_number == 2:
		core.mesh = BoxMesh.new()
		(core.mesh as BoxMesh).size = Vector3(0.3, 0.36, 0.2)
		core.scale = Vector3.ONE
	add_child(sparks)
	make_player()

func responsive_warehouse_hud() -> bool:
	return true

func make_ui() -> void :
	super.make_ui()
	next_button.text = "Next: Freight Lift" if map_number == 2 else "Next: Boot Room"
	if map_number == 3:
		master = preload("res://game/expert_route_card.gd").new()
		master.mount(self, [kick_button, smash_button], ["Kick", "Smash"], "Boot Room")

func add_stage_actions() -> void :
	smash_button = Button.new()
	smash_button.text = "Smash [E]"
	smash_button.custom_minimum_size = Vector2(135, 54)
	smash_button.focus_mode = Control.FOCUS_NONE
	smash_button.pressed.connect(smash)
	actions.add_child(smash_button)
	actions.move_child(smash_button, 1)
	next_button = Button.new()
	next_button.focus_mode = Control.FOCUS_NONE
	next_button.custom_minimum_size.y = 54
	next_button.pressed.connect(open_cyber)
	actions.add_child(next_button)

func add_piece(p: Vector3, brace: bool) -> void :
	var b: = wall(p, Vector3(0.62, 1.04, 0.98), BRACE_COLOR if brace else CRATE_COLOR)
	if brace:
		var plank: = Art.box(b, Vector3(0, 0, 0.504), Vector3(0.11, 0.91, 0.027), GOLD)
		plank.rotation.z = 0.52
		plank = Art.box(b, Vector3(0, 0, 0.505), Vector3(0.11, 0.91, 0.027), GOLD)
		plank.rotation.z = - 0.52
	else:
		for y in [ - 0.35, 0.35]:
			Art.box(b, Vector3(0, y, 0.502), Vector3(0.62, 0.08, 0.027), COPPER)
	pieces.append(b)
	is_brace.append(brace)

func reset_load(i: int) -> void :
	remove_body(loads[i])
	var b: = RigidBody3D.new()
	b.collision_mask = 1
	b.collision_layer = 4
	b.axis_lock_linear_y = true
	b.gravity_scale = 0
	b.mass = 1.8
	b.linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	b.linear_damp = 0.45
	b.continuous_cd = true
	add_child(b)
	b.position = Vector3(START_X, 0.36, lane_positions[i])
	var hull: = SphereShape3D.new()
	hull.radius = 0.34
	collider(b, hull)
	Art.oval(b, Vector3.ZERO, Vector3.ONE * 0.34, cargo_skins[i], 0.41)
	Art.box(b, Vector3(0, 0.26, 0), Vector3(0.105, 0.026, 0.35), IRON)
	loads[i] = b
	moving[i] = false
	start_times[i] = 0.0
	docked[i] = false
	cradle_words[i].text = ["A", "B"][i] + (" · EMPTY" if map_number == 3 else "")
	cradle_words[i].modulate = Color("#ffe3ac")
	(dock_rims[i].material_override as StandardMaterial3D).emission_enabled = false

func restart() -> void :
	mark_this_run = false
	for b in pieces:
		remove_body(b)
	for f in held_fragments:
		remove_body(f)
	held_fragments.clear()
	pieces.clear()
	is_brace.clear()
	remove_body(rack)
	rack = null
	for p in crate_positions:
		add_piece(p, false)
	for p in brace_positions:
		add_piece(p, true)
	for i in range(loads.size()):
		reset_load(i)
	player.position = READY_POSITION
	pig.rotation.y = 0.91
	reset_pork_stage()
	has_goal = false
	kicks = 0
	crate_hits = 0
	stamp = 0.0
	pause_save = false
	visit_saved = false
	complete = false
	unlocked = false
	broken_support = false
	failed_shots = 0
	rise = -1.0
	core.hide()
	sparks.reset()
	if lift:
		lift.position = destination + Vector3(-1.04, - 0.48, 0)
	status.text = "Smash the lane crates, but leave the marked rack supports." if map_number == 2 else "Clear both lanes and send the two loads into their marked cradles."
	update_hud()

func closest_smash_piece() -> StaticBody3D:
	if broken_support: return null
	var selected: = -1
	var max_dist: = 1.15
	for i in range(pieces.size()):
		var at: = pieces[i].position
		var d: = Vector2(at.x - player.position.x, at.z - player.position.z).length()
		if d < max_dist:
			selected = i
			max_dist = d
	return pieces[selected] if selected >= 0 else null

func resolve_staged_smash() -> void :
	var selected: = pieces.find(contact_body)
	if selected < 0: return
	var p: = pieces[selected].position
	var brace: = is_brace[selected]
	remove_body(pieces[selected])
	pieces.remove_at(selected)
	is_brace.remove_at(selected)
	break_planks(p)
	sparks.fire(p, 12, 1.25)
	stamp = 0.31
	play_sound(3)
	if brace:
		broken_support = true
		rack = RigidBody3D.new()
		add_child(rack)
		rack.position = Vector3( - 0.99, 1.7, 0)
		rack.collision_layer = 1
		rack.collision_mask = 1
		rack.mass = 4
		var crossbar: = BoxShape3D.new()
		crossbar.size = Vector3(0.77, 0.34, 1.45)
		collider(rack, crossbar)
		Art.box(rack, Vector3.ZERO, crossbar.size, BRACE_COLOR, 0.5)
		status.text = "A rack support broke. Retry and leave the striped supports standing."
	else:
		crate_hits += 1
		status.text = "Lane %s clear. Line up its load." % ("A" if p.z < 0 else "B") if map_number == 3 else "Lane obstruction cleared."

func kick() -> void :
	if complete or unlocked or broken_support or rise >= 0.0 or smashing:
		return
	var closest: = -1
	var dist: = 1.46
	for i in range(loads.size()):
		if moving[i] or docked[i]:
			continue
		var at: = loads[i].position
		var d: = Vector2(at.x - player.position.x, at.z - player.position.z).length()
		if d < dist and d > 0.24:
			dist = d
			closest = i
	if closest < 0:
		status.text = "Stand behind a resting load."
		return
	var aim: = loads[closest].position - player.position
	aim.y = 0
	aim = aim.normalized()
	loads[closest].apply_central_impulse(aim * 16.0)
	pig.rotation.y = atan2(aim.x, aim.z)
	pork.action(&"Kick", 0.6)
	moving[closest] = true
	start_times[closest] = 0.0
	kicks += 1
	play_sound(0)
	status.text = "Freight rolling."

func update_hud() -> void :
	if map_number == 3:
		score.text = ("03 · WAREHOUSE / 3 OF 3\nFREIGHT LIFT · %d/2 DOCKED\nA: %s · B: %s" if warehouse_hud_narrow else "03 · WAREHOUSE  /  3 OF 3\nFREIGHT LIFT  ·  %d/2 DOCKED\nA: %s  ·  B: %s") % [docked.count(true), "SEATED" if docked[0] else "EMPTY", "SEATED" if docked[1] else "EMPTY"]
	else:
		score.text = ("03 · WAREHOUSE / 2 OF 3\nCRATE MAZE\n%d/%d DOCKED · %d SMASHES" if warehouse_hud_narrow else "03 · WAREHOUSE  /  2 OF 3\nCRATE MAZE  ·  %d/%d DOCKED  ·  %d SMASHES") % [docked.count(true), loads.size(), crate_hits]
	next_button.visible = visit_saved
	if map_number == 3:
		var lost: = "A load returned." if failed_shots > 0 else ""
		var meter: = "%d/2 cradles filled" % docked.count(true)
		master.refresh("First-Class Freight", "Dock each load on its first kick.", meter, lost, unlocked, visit_saved, ledger.first_class_freight, mark_this_run)

func _physics_process(delta: float) -> void :
	if not may_run:
		return
	if reset_queued or Input.is_action_just_pressed("restart"):
		reset_queued = false
		restart()
	if complete:
		return
	advance_player(delta)
	if Input.is_action_just_pressed("smash"):
		smash()
	if Input.is_action_just_pressed("kick"):
		kick()
	kick_button.disabled = broken_support or unlocked or rise >= 0.0 or smashing
	smash_button.disabled = broken_support or unlocked or smash_live
	stamp = maxf(0.0, stamp - delta)
	sparks.tick(delta)
	if not broken_support:
		track_loads(delta)
	if rise >= 0.0 and not unlocked:
		rise = minf(1.0, rise + delta / 1.12)
		lift.position.y = destination.y - 0.48 + 0.83 * smoothstep(0.0, 1.0, rise)
		if rise >= 1.0:
			unlocked = true
			core.show()
			sparks.fire(destination, 16, 1.04)
			status.text = "Both loads raised the lift. Collect the Warehouse core."
	if unlocked:
		core.rotate_y(delta * 1.9)
		if player.position.distance_to(destination) < 0.58:
			if not pause_save:
				var expert: = map_number == 3 and failed_shots == 0 and kicks == loads.size()
				var result: Error = ledger.record_route_mastery("warehouse") if expert else ledger.record_clear("warehouse", map_number)
				if result == OK:
					complete = true
					mark_this_run = expert
					visit_saved = true
					core.hide()
					pork.action(&"Celebrate", 1.13)
					play_sound(2)
					status.text = "Dispatch saved. Freight Lift is open." if map_number == 2 else ("Warehouse core and First-Class Freight saved." if expert else "Warehouse core saved. All three maps clear.")
				else:
					pause_save = true
					status.text = "Checkpoint could not save. Step out of the pickup and retry."
		else:
			pause_save = false
	var dims: = get_viewport().get_visible_rect().size
	camera.size = maxf(11.5, 15.8 / maxf(0.45, dims.x / maxf(dims.y, 1.0)))
	update_hud()

func lane_clear(i: int) -> bool:
	for n in range(pieces.size()):
		if not is_brace[n] and absf(pieces[n].position.z - lane_positions[i]) < 0.58:
			return false
	return true

func track_loads(delta: float) -> void :
	for i in range(loads.size()):
		if not moving[i]:
			continue
		start_times[i] += delta
		var b: = loads[i]
		var goal: = Vector3(RECEIVER_X, 0.36, lane_positions[i])
		if b.position.distance_to(goal) < 0.56 and b.linear_velocity.x > 0.28 and lane_clear(i):
			moving[i] = false
			docked[i] = true
			if map_number == 3:
				cradle_words[i].text = ["A", "B"][i] + " · SEATED"
				cradle_words[i].modulate = Color("#a2ead7")
			b.linear_velocity = Vector3.ZERO
			var lamp: = dock_rims[i].material_override as StandardMaterial3D
			lamp.emission = TEAL
			lamp.emission_enabled = true
			lamp.emission_energy_multiplier = 0.48
			sparks.fire(goal, 9, 0.95)
			play_sound(1)
			status.text = "Freight %s seated." % ["A", "B"][i]
		elif start_times[i] > 5.8 or (start_times[i] > 1.35 and b.linear_velocity.length() < 0.46):
			failed_shots += 1
			reset_load(i)
			status.text = "Load returned. Clear its lane and line up the cradle."
	if not unlocked and rise < 0.0 and docked.count(true) == loads.size():
		if map_number == 2:
			unlocked = true
			core.show()
			status.text = "Freight docked. Collect the dispatch pass."
		else:
			rise = 0.0
			status.text = "Both cradles loaded. The lift is rising."

func open_cyber() -> void :
	if not visit_saved:
		return
	if map_number == 2 and ledger.can_enter("warehouse", 3):
		get_tree().change_scene_to_file("res://freight_lift.tscn")
	elif map_number == 3 and ledger.can_enter("cyber", 1):
		get_tree().change_scene_to_file("res://boot_room.tscn")
