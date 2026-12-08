extends "res://game/clockwork.gd"
const Artist = preload("res://game/grumble_actor.gd")
const PhaseRail = preload("res://game/clock_phase_readout.gd")
const Ledger = preload("res://game/chapter_progress.gd")
const TITLES: = ["COUNTERWEIGHT CELLAR", "ESCAPEMENT WALK", "CLOCK TOWER"]
const ONE_STATION: Array[Vector3] = [Vector3(-1.6, 0, 1.48)]
const ONE_RAIL: Array[Vector3] = [Vector3(-5.8, 0, 0.3)]
const WALK_STATION: Array[Vector3] = [Vector3(-3.64, 0, -1.16), Vector3(2.72, 0, 2.33)]
const WALK_RAIL: Array[Vector3] = [Vector3(-7.03, 0, -2.77), Vector3( - 0.96, 0, 0.85)]
const WHITE_ZONE: = Color("#f0e0a8")
const STEP_RECHARGE: = 2.85
@export_range(1, 3) var map_number: = 1
var ledger: RefCounted
var allowed: = false
var pass_saved: = false
var walked_for_charge: = 0.0
var alignment_time: = -1.0
var major_gear: Node3D
var linked_gear: Node3D
var sculpt: Node3D
var dial: Control
var action_call: Label
var auxiliary: HBoxContainer
var retry_touch: Button
var motion_touch: Button
var key_hint: Label
var compact_clock: = false
var offbeat_presses: = 0
var tower_precision: = false
var rail_flags: Array[Label3D] = []

func _ready() -> void :
	ledger = Ledger.new()
	allowed = ledger.open() == OK and ledger.can_enter("clockwork", map_number)
	super._ready()
	if not allowed:
		status.text = "Finish the previous map first."
		kick_button.disabled = true
		catch_button.disabled = true
		restore_button.disabled = true

func station_points() -> Array[Vector3]:
	if map_number == 1: return ONE_STATION
	if map_number == 2: return WALK_STATION
	return STATIONS

func rail_points() -> Array[Vector3]:
	if map_number == 1: return ONE_RAIL
	if map_number == 2: return WALK_RAIL
	return RAILS

func target_phase(i: int) -> float:
	if map_number == 1: return 1.72
	if map_number == 2: return [1.73, 1.28][i]
	return TARGET[i]

func target_radius(i: int) -> float:
	if map_number == 1: return 0.64
	if map_number == 2: return [0.47, 0.38][i]
	return WINDOWS[i]

func max_charges() -> int:
	return 1 if map_number == 2 else MAX_CHARGES

func new_phase(i: int) -> float:
	if map_number == 2: return [3.4, 2.4][i]
	return END_TIME

func forward_time(i: int, delta: float) -> float:
	if map_number == 2: return fposmod(phase[i] + delta * (0.48 if i == 0 else 0.66), END_TIME)
	return super.forward_time(i, delta)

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
	sculpt = Artist.new()
	pig.add_child(sculpt)

func reset_performance() -> void :
	pig.position.y = 0
	sculpt.position.y = 0.03 - player.position.y
	sculpt.reset_pose()

func act_clock(id: StringName, at: Vector3) -> void :
	if fixed_view: return
	var near: = at - player.position
	near.y = 0
	if near.length() > 0.14 and not has_goal: pig.rotation.y = atan2(near.x, near.z)
	sculpt.action(id, {&"Rewind": 0.91, &"Catch": 0.71, &"Restore": 0.91, &"Celebrate": 1.12}[id])

func step_performance(delta: float, distance: float) -> void :
	pig.position.y = 0
	sculpt.position.y = 0.03 - player.position.y
	if fixed_view:
		if sculpt.current != &"Idle": sculpt.reset_pose()
		sculpt.animator.pause()
		sculpt.animator.seek(0.0, true)
	else:
		if not sculpt.animator.is_playing() and sculpt.current == &"Idle":
			sculpt.reset_pose()
		sculpt.step(delta, distance / maxf(delta, 0.001), distance)

func make_room() -> void :
	super.make_room()
	dress_timeworks()
	for i in range(station_points().size()):
		var o: = rail_points()[i]
		var center: = o + Vector3(SPAN * target_phase(i) / END_TIME, 0.0, 0)
		var half: = SPAN * target_radius(i) / END_TIME
		for side in [-1, 1]:
			var at: = center + Vector3(side * half, 0, - 0.49)
			Art.box(self, at + Vector3.UP * 0.35, Vector3(0.066, 0.48, 0.082), GOLDEN, 0.49)
			Art.box(self, at + Vector3.UP * 0.61, Vector3(0.145, 0.07, 0.18), MINT, 0.38)
		var flag: = Label3D.new()
		add_child(flag)
		flag.position = station_points()[i] + Vector3(0, 0.63, - 0.43)
		flag.font_size = 58
		flag.pixel_size = 0.0064
		flag.outline_size = 12
		flag.modulate = WHITE_ZONE
		flag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		flag.no_depth_test = true
		rail_flags.append(flag)
	label_at(TITLES[map_number - 1], Vector3(-5.78, 2.01, -3.85), WHITE_ZONE, 0.0067)
	if map_number < 3:
		var pass_mesh: = BoxMesh.new()
		pass_mesh.size = Vector3(0.31, 0.4, 0.18)
		core.mesh = pass_mesh
		core.scale = Vector3.ONE
	if map_number == 1:

		Art.box(wheels[0], Vector3(0, 0.53, 0), Vector3(0.057, 0.49, 0.067), BRASS, 0.45)
		Art.box(wheels[0], Vector3(0, 0.88, 0), Vector3(0.37, 0.26, 0.22), INK, 0.44)
	elif map_number == 2:

		static_box(Vector3( - 0.87, 0.38, -1.82), Vector3(0.22, 0.76, 4.34), SHALE)
		for z in [-3.73, -2.9, -2.07, -1.24, - 0.41, 0.42]:
			Art.box(self, Vector3( - 0.87, 0.87, z), Vector3(0.31, 0.1, 0.57), BRASS, 0.39)
		for x in [-3.27, -2.64, -2.01, -1.38, - 0.75, - 0.12, 0.51, 1.14, 1.77, 2.4]:
			Art.box(self, Vector3(x, 0.06, 2.25), Vector3(0.34, 0.029, 0.32), Color("#4b776f"), 0.31)
		label_at("WALK TO RECHARGE", Vector3( - 0.89, 0.43, 2.8), WHITE_ZONE, 0.0055)
	else:
		major_gear = Node3D.new()
		add_child(major_gear)
		major_gear.position = Vector3(5.37, 2.39, -3.92)
		build_gear(major_gear, 1.02)
		Art.box(major_gear, Vector3(0.71, 0.04, 0.3), Vector3(0.54, 0.12, 0.07), MINT, 0.33)
		linked_gear = Node3D.new()
		add_child(linked_gear)
		linked_gear.position = Vector3(7.0, 1.8, -3.93)
		build_gear(linked_gear, 0.67)
		Art.box(linked_gear, Vector3(0.35, 0, 0.2), Vector3(0.32, 0.08, 0.058), MINT, 0.33)
		label_at("ALIGNMENT", Vector3(5.51, 3.62, -3.83), WHITE_ZONE, 0.006)

func dress_timeworks() -> void :
	for i in range(5):
		var x: = -6.1 + float(i) * 3.04
		var border: = Color("#896458")
		for edge in [-1, 1]:
			Art.box(self, Vector3(x + float(edge) * 1.37, 1.26, -3.99), Vector3(0.1, 2.55, 0.09), border, 0.61)
		Art.box(self, Vector3(x, 2.53, -4.28), Vector3(2.81, 0.14, 0.38), border, 0.5)
		if i % 2 == 0:
			var pulse: = OmniLight3D.new()
			add_child(pulse)
			pulse.position = Vector3(x - 0.31, 1.0, -3.37)
			pulse.omni_range = 3.3
			pulse.light_color = MINT if i == 2 else GOLDEN
			pulse.light_energy = 0.61
			Art.oval(self, Vector3(x - 0.31, 1.0, -3.95), Vector3(0.14, 0.14, 0.1), pulse.light_color, 0.28, 0.55)
	for j in range(14):
		var x: = -7.47 + float(j) * 1.04
		Art.box(self, Vector3(x, 0.067, 4.3), Vector3(0.78, 0.025, 0.059), Color("#a47459"), 0.4)

func make_ui() -> void :
	super.make_ui()
	action_call = Label.new()
	action_call.name = "ClockInstruction"
	hud.add_child(action_call)
	hud.move_child(action_call, 2)
	action_call.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	action_call.modulate = WHITE_ZONE
	dial = PhaseRail.new()
	dial.name = "ClockPhaseRail"
	dial.custom_minimum_size.y = 20
	dial.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(dial)
	hud.move_child(dial, 3)
	auxiliary = HBoxContainer.new()
	hud.add_child(auxiliary)
	for c in actions.get_children():
		if c is Button and c.text.begins_with("Retry"): retry_touch = c
		if c is Label: key_hint = c
		if c is Button and c.text.begins_with("Motion"):
			motion_touch = c
			c.pressed.connect(fit_clock_ui)
	get_viewport().size_changed.connect(fit_clock_ui)
	fit_clock_ui()

func fit_clock_ui() -> void :
	var dim: = get_viewport().get_visible_rect().size
	var narrow_row: = dim.x < 560.0
	compact_clock = dim.x < 1100.0 or dim.x / maxf(dim.y, 1.0) < 1.1

	var row: HBoxContainer = auxiliary if narrow_row else actions
	for button: Button in [restore_button, motion_touch, next_button]:
		if button.get_parent() != row: button.reparent(row, false)
	auxiliary.visible = narrow_row
	(hud.get_child(0) as Label).add_theme_font_size_override("font_size", 16 if compact_clock else 23)
	score.add_theme_font_size_override("font_size", 16 if compact_clock else 25)
	status.add_theme_font_size_override("font_size", 15 if compact_clock else 20)
	action_call.add_theme_font_size_override("font_size", 16 if compact_clock else 22)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	kick_button.text = "Rewind" if compact_clock else "Rewind  [Q]"
	catch_button.text = "Catch" if compact_clock else "Catch  [E]"
	restore_button.text = "Restore" if compact_clock else "Restore  [C]"
	retry_touch.text = "Retry" if compact_clock else "Retry  [R]"
	motion_touch.text = ("Motion off" if fixed_view else "Motion on") if compact_clock else ("Motion: off" if fixed_view else "Motion: on")

	if not next_button.text.begins_with("Continue"):
		next_button.text = "Next map" if compact_clock else ["Next: Escapement Walk", "Next: Clock Tower", "Next: Domino Engine"][map_number - 1]
	kick_button.custom_minimum_size.x = 86 if compact_clock else 132
	catch_button.custom_minimum_size.x = 76 if compact_clock else 107
	retry_touch.custom_minimum_size.x = 64 if compact_clock else 132
	key_hint.visible = not compact_clock
	update_hud()

func add_stage_actions() -> void :
	super.add_stage_actions()
	next_button.text = ["Next: Escapement Walk", "Next: Clock Tower", "Next: Domino Engine"][map_number - 1]
	for c in actions.get_children():
		if c is Button and c.text == "Underground": c.hide()
	if map_number == 2: restore_button.hide()

func open_domino_engine() -> void :
	if not pass_saved: return
	if map_number == 1 and ledger.can_enter("clockwork", 2):
		get_tree().change_scene_to_file("res://escapement_walk.tscn")
	elif map_number == 2 and ledger.can_enter("clockwork", 3):
		get_tree().change_scene_to_file("res://clock_tower.tscn")
	elif map_number == 3 and ledger.can_enter_finale():
		get_tree().change_scene_to_file("res://expanded_domino_engine.tscn")

func restart() -> void :
	pass_saved = false
	walked_for_charge = 0.0
	offbeat_presses = 0
	tower_precision = false
	alignment_time = -1.0
	super.restart()
	if is_instance_valid(major_gear):
		major_gear.rotation.z = - 0.78
		linked_gear.rotation.z = 1.2
	status.text = ["Rewind the counterweight and catch it inside the marked window.", "Catch both moving wheels. Walking earns each new rewind.", "Catch two wheels to align the tower. Two clean rewinds earn Perfect Time."][map_number - 1]

func kick() -> void :
	if not allowed or alignment_time >= 0.0: return
	if map_number == 2 and charges == 0 and not rewind_live:
		status.text = "Walk to rebuild the rewind charge."
		return
	var index: = station_near()
	if map_number == 2 and index >= 0 and phase[index] < target_phase(index) - target_radius(index) + 0.06:
		status.text = "Wait for the moving wheel to pass the catch mark. No charge used."
		return
	super.kick()

func catch_gear() -> void :
	if not allowed: return
	if rewind_live and (station_near() != rewind_index or not in_window(rewind_index)):
		offbeat_presses += 1
	super.catch_gear()

func restore_charges() -> void :
	if not allowed: return
	if map_number == 2:
		if charges == 0 and not rewind_live: status.text = "Keep walking. This floor recharges the rewind."
		return
	super.restore_charges()

func gear_latched(index: int) -> void :
	if map_number == 1:
		open_latched_gate("Counterweight latched. Collect the cellar pass.")
	elif index == 0:
		status.text = "Wheel I latched. Walk to Wheel II to recharge." if map_number == 2 else "Wheel I latched. Move to Wheel II."
	elif map_number == 2:
		open_latched_gate("Both wheels caught. Collect the escapement pass.")
	else:
		tower_precision = time_uses == 2 and offbeat_presses == 0 and recoveries == 0
		alignment_time = 0.0
		status.text = "Both wheels latched. The tower gears are aligning."
		play_sound(4)

func _physics_process(delta: float) -> void :
	if not allowed: return
	var before: = player.position
	var reset_now: = reset_queued or Input.is_action_just_pressed("restart")
	super._physics_process(delta)
	if map_number == 2 and not reset_now and charges == 0 and not rewind_live and not unlocked:
		walked_for_charge += before.distance_to(player.position)
		if walked_for_charge >= STEP_RECHARGE:
			charges = 1
			walked_for_charge = 0.0
			recoveries += 1
			status.text = "Movement restored one free rewind."
			play_sound(4)
			act_clock(&"Restore", player.position)
	if alignment_time >= 0.0 and not unlocked:
		alignment_time += delta
		var progress_value: = smoothstep(0.0, 1.35, alignment_time)
		major_gear.rotation.z = lerpf( - 0.78, 0.0, progress_value)
		linked_gear.rotation.z = lerpf(1.2, 0.0, progress_value)
		if alignment_time >= 1.35 and absf(major_gear.rotation.z) < 0.02 and absf(linked_gear.rotation.z) < 0.02:
			open_latched_gate("Tower aligned. Recover the last district core.")
	update_hud()

func update_clock_guide() -> void :
	var location: = station_near()
	for i in range(rail_flags.size()):
		var words: = "LOCKED"
		if captured[i]: words = "LATCHED"
		elif rewind_live and rewind_index == i: words = "CATCH!" if in_window(i) else "WINDING"
		elif i == 0 or captured[0]: words = "READY" if i == location and charges > 0 else str(i + 1)
		if words != rail_flags[i].text: rail_flags[i].text = words
	var call: = "WALK TO THE ACTIVE CLOCK"
	if complete:
		call = "PERFECT TIME SAVED" if map_number == 3 and ledger.tower_perfect_time else "CHECKPOINT SAVED"
	elif unlocked: call = "GATE OPEN · RECOVER THE CORE" if map_number == 3 else "GATE OPEN · COLLECT THE PASS"
	elif alignment_time >= 0.0: call = "BOTH LATCHED · ALIGNING THE TOWER"
	elif rewind_live:
		if location != rewind_index: call = "RETURN TO CLOCK %d" % [rewind_index + 1]
		elif in_window(rewind_index): call = "CATCH NOW"
		elif phase[rewind_index] > target_phase(rewind_index): call = "WAIT FOR THE MARKED WINDOW"
		else: call = "WINDOW PASSED · TRY AGAIN"
	elif charges == 0:
		call = ("WALK TO RECHARGE · %.0f%%" % clampf(walked_for_charge / STEP_RECHARGE * 100, 0, 100)) if map_number == 2 else "RESTORE FREE · LATCHED GEARS STAY"
	elif ready_delay > 0.0: call = "RESETTING GEARS"
	elif location >= 0:
		call = "WAIT FOR THE WHEEL TO PASS THE MARK" if map_number == 2 and phase[location] < target_phase(location) - target_radius(location) + 0.06 else "REWIND CLOCK %d" % [location + 1]
	if action_call.text != call: action_call.text = call
	dial.visible = rewind_live
	if rewind_live:
		var target: = target_phase(rewind_index)
		var radius: = target_radius(rewind_index)
		dial.place(phase[rewind_index] / END_TIME, (target - radius) / END_TIME, (target + radius) / END_TIME, in_window(rewind_index) and location == rewind_index, true)

func update_hud() -> void :
	update_clock_guide()

	var line: = "%d/%d CAUGHT · %d CHARGES" % [captured.count(true), station_points().size(), charges]
	if rewind_live:
		line += " · CATCH NOW" if in_window(rewind_index) else " · WINDING"
	elif map_number == 2 and charges == 0:
		line += " · WALK %.0f%%" % clampf(walked_for_charge / STEP_RECHARGE * 100, 0, 100)
	var heading: = "08 · CLOCKWORK / %d OF 3\n%s · %s" % [map_number, TITLES[map_number - 1], line]
	if compact_clock: heading = """08 · CLOCKWORK %d/3
%s
%d/%d CAUGHT · %d %s""" %[map_number, TITLES[map_number - 1], captured.count(true), station_points().size(), charges, "CHARGE" if charges == 1 else "CHARGES"]
	if heading != status_hud:
		score.text = heading
		status_hud = heading
	restore_button.disabled = charges != 0 or rewind_live or unlocked
	next_button.visible = pass_saved
	catch_button.disabled = not rewind_live
	kick_button.disabled = rewind_live or ready_delay > 0.0 or unlocked or charges == 0 or alignment_time >= 0.0

func clock_clear_message() -> String:
	if map_number < 3: return "Clockwork pass secured."
	return "Perfect Time earned. Clockwork core recovered." if tower_precision else "Clockwork core recovered. All 24 district maps are clear."

func record_clock_clear() -> Error:
	var code: Error = ledger.record_tower_perfect_time() if map_number == 3 and tower_precision else ledger.record_clear("clockwork", map_number)
	pass_saved = code == OK
	return code
