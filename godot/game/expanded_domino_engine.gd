extends "res://game/finale.gd"

const StationRigs: = [preload("res://game/oynk_finale_actor.gd"), preload("res://game/penny_actor.gd"), 
	preload("res://game/porkchop_actor.gd"), preload("res://game/glitch_actor.gd"), 
	preload("res://game/snort_actor.gd"), preload("res://game/truffle_actor.gd"), 
	preload("res://game/nibbles_actor.gd"), preload("res://game/grumble_actor.gd")]
const PhaseRail = preload("res://game/clock_phase_readout.gd")
const Ledger = preload("res://game/chapter_progress.gd")
var ledger: RefCounted
var allowed: = false
var replaying: = false
var finish_loaded: = false
var replay_button: Button
var active_visual: Node3D
var departing: Node3D
var departure_clock: = 0.0
var entrance_pose: Node3D
var entrance_clock: = 0.0
var cast_stands: Array[Node3D] = []
var station_acts: Array[String] = []
var active_id: = -1
var finale_phase: Control
var finale_cue: Label
var auxiliary: HBoxContainer
var retry_touch: Button
var motion_touch: Button
var key_hint: Label
var compact_finale: = false
var frame_center: = Vector3.ZERO
var frame_width: = 20.25
var frame_station: = -1
var room_titles: Array[Label3D] = []
const AUXILIARY_WAKE_DELAY: = 2.6
var auxiliary_wake: = -1.0
var auxiliary_lamps: Node3D
const Epilogue = preload("res://game/domino_engine_epilogue.gd")
const OpeningPrefs = preload("res://intro/expanded_boot.gd")
var epilogue: Node3D

func _ready() -> void :
	ledger = Ledger.new()
	allowed = ledger.open() == OK and ledger.can_enter_finale()
	super._ready()
	if not allowed:
		status.text = "Recover the eight district cores before starting the Domino Engine."
		kick_button.disabled = true
		secondary.hide()
		recover_btn.hide()
		for c in actions.get_children():
			if c is Button and c.text.begins_with("Retry"): c.hide()

func make_room() -> void :
	super.make_room()
	for child in get_children():
		if child is Label3D: room_titles.append(child)
	make_auxiliary_panel()

func make_auxiliary_panel() -> void :

	var panel: = Node3D.new()
	panel.name = "AuxiliaryWallPanel"
	add_child(panel)
	panel.position = Vector3(5.12, 1.38, -4.41)
	Art.box(panel, Vector3.ZERO, Vector3(0.57, 0.65, 0.035), Color("#302936"), 0.24)
	Art.box(panel, Vector3(0, 0, 0.021), Vector3(0.44, 0.53, 0.016), Color("#443947"), 0.32)
	Art.box(panel, Vector3(0, - 0.134, 0.034), Vector3(0.25, 0.018, 0.009), Color("#6d5355"))
	Art.box(panel, Vector3(0.167, 0.015, 0.034), Vector3(0.018, 0.28, 0.009), Color("#56444e"))
	auxiliary_lamps = Node3D.new()
	auxiliary_lamps.name = "AuxiliaryStandby"
	panel.add_child(auxiliary_lamps)
	for x in [ - 0.068, 0.068]:
		var lens: = Art.box(auxiliary_lamps, Vector3(x, 0.093, 0.036), Vector3(0.064, 0.06, 0.009), Color("#dcb67d"))
		var mat: = lens.material_override as StandardMaterial3D
		mat.emission_enabled = true
		mat.emission = Color("#dcb67d")
		mat.emission_energy_multiplier = 0.22
	auxiliary_lamps.hide()

func step_auxiliary(delta: float) -> void :
	if auxiliary_wake < 0.0: return
	auxiliary_wake -= delta
	if auxiliary_wake <= 0:
		auxiliary_wake = -1.0
		if complete and finish_loaded and ledger.finale_cleared:
			auxiliary_lamps.show()
			if is_instance_valid(epilogue):
				epilogue.begin(fixed_view or OpeningPrefs.reduced())

func station_rig(i: int, parent: Node3D) -> Node3D:
	var visual: Node3D = StationRigs[i].new()
	visual.name = CREW[i] + "Rig"
	visual.set_meta(&"cast_member", CREW[i])
	parent.add_child(visual)
	return visual

func install_station_visual(index: int) -> void :
	if is_instance_valid(departing):
		delete_owned(departing)
		departing = null
	if is_instance_valid(active_visual) and active_id + 1 == index and not fixed_view:

		departing = active_visual
		departing.reparent(self, true)
		departure_clock = 0.72
		if not departing.visible: departing.show()
	if is_instance_valid(entrance_pose):
		delete_owned(entrance_pose)
		entrance_pose = null
	for member in pig.get_children():
		delete_owned(member)
	hooves.clear()
	pig.position.y = 0
	pig.scale = Vector3.ONE
	penny_visual = null
	actor = null
	active_visual = station_rig(index, pig)
	if index == 1: penny_visual = active_visual
	active_id = index
	active_visual.position.y = 0.08 - 0.6
	if fixed_view: hold_neutral(active_visual)

func clear_scene_props() -> void :
	if is_instance_valid(departing): delete_owned(departing)
	if is_instance_valid(entrance_pose): delete_owned(entrance_pose)
	if is_instance_valid(active_visual): delete_owned(active_visual)
	departing = null
	entrance_pose = null
	active_visual = null
	active_id = -1
	cast_stands.clear()
	epilogue = null
	station_acts.clear()
	super.clear_scene_props()

func hold_neutral(visual: Node3D) -> void :
	if visual.current != &"Idle": visual.reset_pose()
	var animation: AnimationPlayer = visual.clips if visual.has_method("tick") else visual.animator
	animation.pause()
	animation.seek(0, true)

func act_station(cue: StringName, heading: Vector3 = Vector3.ZERO) -> void :
	if not is_instance_valid(active_visual): return
	station_acts.append("%s:%s" % [CREW[active_id], cue])
	if station_acts.size() > 64: station_acts.pop_front()
	var face: = Vector3(heading.x, 0, heading.z) * (-1.0 if cue == &"Pull" else 1.0)
	if face.length() > 0.1 and cue != &"Dive":
		pig.rotation.y = atan2(face.x, face.z)
	if fixed_view: return
	match cue:
		&"Kick":
			if active_id == 1:
				active_visual.action(&"Kick", 0.47, active_visual.CONTACT_FRAME)
			else:
				active_visual.action(&"Kick", 0.51)
				active_visual.animator.seek(9.0 / 24.0, true)
		&"Redirect": active_visual.action(&"Redirect", 0.72)
		&"Smash":
			active_visual.action(&"Smash", 0.43)
			active_visual.animator.seek(active_visual.CONTACT, true)
		&"Link": active_visual.confirmed_link()
		&"Pulse": active_visual.action(&"Pulse", 0.75)
		&"Pull": active_visual.action(&"MagPull", 0.72)
		&"Repel": active_visual.action(&"MagRepel", 0.72)
		&"Dive":
			if is_instance_valid(entrance_pose): delete_owned(entrance_pose)
			entrance_pose = station_rig(6, self)
			entrance_pose.position = Vector3(player.position.x, 0.08, player.position.z)
			entrance_pose.rotation.y = PI * 0.5
			entrance_pose.action(&"Dive", 0.25)
			entrance_pose.animator.speed_scale = 2.0
			entrance_clock = 0.25
		&"Surface": active_visual.action(&"Surface", 0.56)
		&"Catch": active_visual.action(&"Catch", 0.7)
		&"Rewind": active_visual.action(&"Rewind", 0.87)
		&"Restore": active_visual.action(&"Restore", 0.89)
		&"Celebrate": active_visual.action(&"Celebrate", 1.12)

func finale_burst(pos: Vector3, count: int, strength: float) -> void :
	if not fixed_view: super.finale_burst(pos, count, strength)

func engine_started_pose() -> void :

	pass

func step_station_visual(delta: float, distance: float) -> void :
	if not is_instance_valid(active_visual): return
	pig.position.y = 0
	var at: = player.position
	var floor_y: = - 0.008
	if absf(at.z) <= 0.51: floor_y = 0.096
	else:
		for center in CENTERS:
			if absf(at.x - center.x) < 1.83 and absf(at.z - center.z) < 1.29:
				floor_y = 0.075
				break
	active_visual.position.y = floor_y - at.y
	if fixed_view:
		hold_neutral(active_visual)
		return
	var animation: AnimationPlayer = active_visual.clips if active_id == 1 else active_visual.animator
	if not animation.is_playing() and active_visual.current == &"Idle": active_visual.reset_pose()
	if active_id == 1:
		active_visual.tick(delta, distance / maxf(delta, 0.001))
	else:
		active_visual.step(delta, distance / maxf(delta, 0.001), distance)
		if active_id == 3: active_visual.tick_visor(delta)

func curtain_call() -> void :

	for title in room_titles: title.hide()
	for pod in props:
		for child in pod.get_children():
			if child is Label3D: child.hide()
	pig.hide()
	if is_instance_valid(departing):
		delete_owned(departing)
		departing = null
	for cameo in curtain.get_children():
		delete_owned(cameo)
	cast_stands.clear()
	for i in range(8):
		var pos: = Vector3(-5.94 + i * 1.695, 0.0, -3.64 + absf(float(i) - 3.5) * 0.066)
		Art.cylinder(curtain, pos + Vector3.UP * 0.097, 0.49, 0.19, POWER[i].darkened(0.3))
		Art.cylinder(curtain, pos + Vector3.UP * 0.187, 0.465, 0.035, POWER[i])
		var member: = station_rig(i, curtain)
		member.name = CREW[i] + "Curtain"
		member.position = pos + Vector3.UP * 0.204
		member.scale = Vector3.ONE * 0.92
		cast_stands.append(member)
		if fixed_view: hold_neutral(member)
		else:
			var clips: AnimationPlayer = member.clips if i == 1 else member.animator
			var clip: = &"Celebrate" if clips.has_animation(&"Celebrate") else &"Idle"
			member.action(clip, 1.2)
		make_label(curtain, CREW[i].to_upper(), pos + Vector3(0, 0.24, 0.57), POWER[i], 0.0049)
	make_label(curtain, "OYNKOPOLIS RESTORED", Vector3(0, 2.83, -3.78), MINT, 0.0079)
	epilogue = Epilogue.new()
	epilogue.name = "SilentEpilogue"
	curtain.add_child(epilogue)
	epilogue.prepare(cast_stands, POWER)
	if finish_loaded and ledger.finale_cleared:
		auxiliary_wake = AUXILIARY_WAKE_DELAY

func make_ui() -> void :
	super.make_ui()
	finale_cue = Label.new()
	finale_cue.name = "FinaleState"
	finale_cue.modulate = GOLD
	finale_cue.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hud.add_child(finale_cue)
	hud.move_child(finale_cue, 2)
	finale_phase = PhaseRail.new()
	finale_phase.name = "FinalePhaseRail"
	finale_phase.custom_minimum_size.y = 20
	finale_phase.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(finale_phase)
	hud.move_child(finale_phase, 3)
	auxiliary = HBoxContainer.new()
	hud.add_child(auxiliary)
	for control in actions.get_children():
		if control is Button and control.text.begins_with("Retry"): retry_touch = control
		if control is Button and control.text.begins_with("Motion"):
			motion_touch = control
			control.pressed.connect(fit_finale_ui)
		if control is Label: key_hint = control
	get_viewport().size_changed.connect(fit_finale_ui)
	fit_finale_ui()

func fit_finale_ui() -> void :
	var size: = get_viewport().get_visible_rect().size
	var previously_compact: = compact_finale
	compact_finale = size.x < 810 or size.x / maxf(size.y, 1.0) < 1.1
	var row: HBoxContainer = auxiliary if compact_finale else actions
	for button: Button in [motion_touch, retry_touch, replay_button]:
		if button.get_parent() != row: button.reparent(row)
	auxiliary.visible = compact_finale
	(hud.get_child(0) as Label).add_theme_font_size_override("font_size", 16 if compact_finale else 23)
	score.add_theme_font_size_override("font_size", 17 if compact_finale else 25)
	status.add_theme_font_size_override("font_size", 15 if compact_finale else 20)
	finale_cue.add_theme_font_size_override("font_size", 16 if compact_finale else 21)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if compact_finale else TextServer.AUTOWRAP_OFF
	status.add_theme_color_override("font_outline_color", Color("#121622"))
	status.add_theme_constant_override("outline_size", 7 if compact_finale else 1)
	kick_button.custom_minimum_size.x = 94 if compact_finale else 132
	secondary.custom_minimum_size.x = 83 if compact_finale else 122
	retry_touch.custom_minimum_size.x = 64 if compact_finale else 132
	retry_touch.text = "Retry" if compact_finale else "Retry  [R]"
	motion_touch.text = ("Motion off" if fixed_view else "Motion on") if compact_finale else ("Motion: off" if fixed_view else "Motion: on")
	replay_button.text = "Replay finale" if compact_finale else "Replay team finale"
	key_hint.visible = not compact_finale
	if previously_compact != compact_finale:
		header_cache = ""
		update_hud()
	if fixed_view:
		for member in cast_stands: hold_neutral(member)

func add_stage_actions() -> void :
	super.add_stage_actions()
	for c in actions.get_children():
		if c is Button and c.text == "Clockwork": c.hide()
	replay_button = Button.new()
	replay_button.text = "Replay team finale"
	replay_button.custom_minimum_size.y = 54
	replay_button.focus_mode = Control.FOCUS_NONE
	replay_button.hide()
	replay_button.pressed.connect(replay_engine)
	actions.add_child(replay_button)

func saved_engine_checkpoint() -> bool:
	return allowed and not replaying and ledger.finale_checkpoint == CHECKPOINT and not ledger.finale_cleared

func save_engine_checkpoint() -> Error:
	return ledger.record_engine_checkpoint() if allowed else ERR_UNAUTHORIZED

func save_engine_completion() -> Error:
	if not allowed or not complete or station != 8 or final_drops != 7: return ERR_UNAUTHORIZED
	if not ledger.finale_cleared and ledger.finale_checkpoint != CHECKPOINT:

		var early: Error = ledger.record_engine_checkpoint()
		if early != OK: return early
	var code: Error = ledger.record_engine_clear()
	if code == OK:
		finish_loaded = true
		replaying = false
	return code

func clear_engine_on_retry() -> void :

	pass

func replay_engine() -> void :
	if not allowed or not ledger.finale_cleared: return
	replaying = true
	finish_loaded = false
	restart()

func restart() -> void :
	hud.show()
	auxiliary_wake = -1.0
	auxiliary_lamps.hide()
	for title in room_titles: title.show()
	super.restart()
	if allowed and ledger.finale_cleared and not replaying:
		set_station(7)
		station = 8
		player.position = Vector3(4.22, 0.6, 1.3)
		complete = true
		unlocked = true
		engine_running = false
		final_drops = 7
		core.hide()
		curtain_call()
		finish_loaded = true
		auxiliary_wake = -1.0
		auxiliary_lamps.show()
		epilogue.settle()
		status.text = "DOMINO ENGINE RESTORED. Oynkopolis is back in motion."
	update_hud()

func kick() -> void :
	if allowed: super.kick()

func alternate() -> void :
	if allowed: super.alternate()

func restore_checkpoint() -> void :
	if allowed: super.restore_checkpoint()

func _unhandled_input(event: InputEvent) -> void :
	if allowed: super._unhandled_input(event)

func _physics_process(delta: float) -> void :
	if not allowed: return
	super._physics_process(delta)
	step_auxiliary(delta)
	if is_instance_valid(epilogue):
		if fixed_view: epilogue.low_motion = true
		epilogue.step(delta)
	hud.visible = not is_instance_valid(epilogue) or epilogue.state != "flight" or epilogue.low_motion
	frame_finale(delta)
	if is_instance_valid(departing):
		departure_clock -= delta
		if departure_clock <= 0 or fixed_view:
			delete_owned(departing)
			departing = null
	if is_instance_valid(entrance_pose):
		entrance_clock -= delta
		if entrance_clock <= 0 or fixed_view or not subway:
			delete_owned(entrance_pose)
			entrance_pose = null

func frame_finale(delta: float) -> void :
	var dims: = get_viewport().get_visible_rect().size
	var aspect: = dims.x / maxf(dims.y, 1.0)

	var narrow: = aspect < 0.95
	var center: = Vector3.ZERO
	var width: = 20.25
	if narrow:
		if station < 8:
			center = CENTERS[station] * Vector3(1, 0, 0.88)
			width = 8.4
		elif complete:
			center = Vector3(0, 0, -2.16)
			width = 14.5
		else:
			center = Vector3(0.07, 0, - 0.25)
			width = 13.0
	var mode: = station if not complete else 9
	var transition: = 1.0 if fixed_view or frame_station < 0 or not narrow or rewind else minf(1.0, delta * 10.0)
	frame_center = frame_center.lerp(center, transition)
	frame_width = lerpf(frame_width, width, transition)
	frame_station = mode
	camera.position = HOME + frame_center
	camera.look_at(LOOK + frame_center)
	camera.size = maxf(11.95, frame_width / maxf(0.45, aspect))

func update_hud() -> void :
	super.update_hud()
	if not is_instance_valid(finale_cue): return
	var call: = ""
	if complete:
		if not is_instance_valid(epilogue) or epilogue.state in ["waiting", "signal"]: call = "ALL EIGHT HOME"
	elif station == 8: call = "COLLECT THE FINAL CORE" if unlocked else "ENGINE RUNNING · %d/7 DOMINOES" % final_drops
	elif station == 7:
		call = "CATCH NOW" if rewind and absf(gear_phase - CATCH_AT) <= CATCH_WIDTH and near(at(0, 0.65), 0.86) else ("WAIT FOR THE MARKED WINDOW" if rewind else ("RESTORE FREE · SEVEN HANDOFFS KEPT" if charges == 0 else "GRUMBLE · REWIND THEN CATCH"))
	elif station == 6 and subway:
		call = "FAR MOUTH READY · PRESS SURFACE" if near(at(1.06, 0), 0.18) else "FOLLOW THE TUNNEL TO THE FAR MOUTH"
	else: call = "%s · HANDOFF %d OF 8" % [CREW[station].to_upper(), station + 1]
	if finale_cue.text != call: finale_cue.text = call
	finale_phase.visible = station == 7 and rewind
	if finale_phase.visible:
		finale_phase.place(gear_phase, CATCH_AT - CATCH_WIDTH, CATCH_AT + CATCH_WIDTH, call == "CATCH NOW", true)
	if compact_finale:
		var summary: = "%d/8 HANDOFFS" % station
		if complete:
			summary = "CAMPAIGN CLEARED"
		elif station == 7:
			summary += " · %d %s" % [charges, "CHARGE" if charges == 1 else "CHARGES"]
		var compact_score: = "09 · DOMINO ENGINE\n" + summary
		if score.text != compact_score: score.text = compact_score
		kick_button.text = ("Surface" if subway else ACTIONS[station]) if station < 8 else "Complete"
		secondary.text = "Redirect" if station == 1 else ("Repel" if station == 5 else "Catch")
		recover_btn.text = "Restore"
	else: recover_btn.text = "Restore  [C]"
	if is_instance_valid(replay_button):
		replay_button.visible = allowed and finish_loaded and complete
