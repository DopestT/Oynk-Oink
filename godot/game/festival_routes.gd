extends "res://game/festival.gd"

const Snort = preload("res://game/snort_actor.gd")
const Ledger = preload("res://game/chapter_progress.gd")
const CUE_DARK: = Color("#392c4e")
const CUE_LIT: = Color("#ffe3a7")
const CUE_READY: = Color("#98efda")
const SOUND_MARK: = Vector3(-4.14, 0, - 0.32)
const FORK_MARK: = Vector3(0.0, 0, 0.48)
const MAX_ENCORE_PULSES: = 4
const SHOW_BUILD: = 0.37
var artist: Node3D
var launch_hint: Label3D
var aim_plate: MeshInstance3D
var aim_tip: Label
var pad_words: Array[Label3D] = []
var rail_arms: Array[Node3D] = []
var pulse_time: = 0.0
var concert_age: = -1.0
var wasted_attempts: = 0
var returned_drums: = 0
var fork_pair: = false
var clean_show: = false
var missed_this_shot: = false
var last_hint: = ""
var compact: = false
var retry_touch: Button
var device_hint: Label
const STAGE_MARK: = Vector3(0.36, 0, 0.94)
const SINGLE_DRUM: Array[Vector3] = [Vector3(-2.87, 0.42, - 0.32)]
const SINGLE_PAD: Array[Vector3] = [Vector3(0.47, 0, - 0.32)]
const FORK_DRUM: Array[Vector3] = [Vector3(-1.44, 0.42, 0.48), Vector3(1.44, 0.42, 0.48)]
const FORK_PAD: Array[Vector3] = [Vector3(-4.19, 0, 0.48), Vector3(4.19, 0, 0.48)]
@export var map_number: = 1
var ledger: RefCounted
var allowed: = false
var pass_saved: = false
var finale_pulsed: = false
var mark_center: MeshInstance3D
var mark_label: Label3D

func _ready() -> void :
	ledger = Ledger.new()
	allowed = ledger.open() == OK and ledger.can_enter("festival", map_number)
	super._ready()
	if not allowed:
		status.text = "Finish the previous district or Festival map before entering."
		kick_button.disabled = true

func drum_layout() -> Array[Vector3]:
	if map_number == 1: return SINGLE_DRUM
	if map_number == 2: return FORK_DRUM
	return START_DRUM

func pad_layout() -> Array[Vector3]:
	if map_number == 1: return SINGLE_PAD
	if map_number == 2: return FORK_PAD
	return PADS

func festival_spawn() -> Vector3:
	if map_number == 1: return Vector3(-6, 0.6, - 0.32)
	if map_number == 2: return Vector3(0, 0.6, 2.84)
	return START

func make_player() -> void :
	player = CharacterBody3D.new()
	player.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	player.collision_layer = 2
	player.collision_mask = 1
	add_child(player)
	var body: = SphereShape3D.new()
	body.radius = 0.41
	collider(player, body)
	pig = Node3D.new()
	player.add_child(pig)
	artist = Snort.new()
	pig.add_child(artist)

func reset_snort() -> void :
	pig.position.y = 0.0
	artist.position.y = 0.025 - player.position.y
	artist.reset_pose()

func snort_pose(cue: String) -> void :
	var key: = {"miss": &"Miss", "pulse": &"Pulse", "clear": &"Celebrate"}.get(cue, &"Idle") as StringName
	artist.action(key, 0.72 if key != &"Celebrate" else 1.1)

func advance_snort(delta: float, travel: float) -> void :
	pig.position.y = 0.0
	artist.position.y = 0.025 - player.position.y
	artist.step(delta, player.get_real_velocity().length(), travel)

func frame_size() -> float:
	var dims: = get_viewport().get_visible_rect().size
	return maxf(11.45, 18.2 / maxf(0.45, dims.x / maxf(1.0, dims.y)))

func make_room() -> void :
	super.make_room()
	if map_number == 1 or map_number == 2:
		core.mesh = BoxMesh.new()
		(core.mesh as BoxMesh).size = Vector3(0.32, 0.36, 0.18)
		core.scale = Vector3.ONE
	elif map_number == 3:
		mark_center = Art.cylinder(self, STAGE_MARK + Vector3.UP * 0.073, 0.55, 0.055, Color("#65517a"))
		mark_label = Label3D.new()
		add_child(mark_label)
		mark_label.text = "STAGE PULSE"
		mark_label.font_size = 38
		mark_label.pixel_size = 0.007
		mark_label.outline_size = 5
		mark_label.position = STAGE_MARK + Vector3.UP * 0.53
	var name_tag: = Label3D.new()
	add_child(name_tag)
	name_tag.text = ["SOUNDCHECK", "PARADE FORK", "THE GRANDSTAND"][map_number - 1]
	name_tag.font_size = 44
	name_tag.pixel_size = 0.009
	name_tag.outline_size = 6
	name_tag.position = Vector3(-1.75, 2.18, -2.9)
	name_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	for i in range(pad_layout().size()):
		var at: = pad_layout()[i]
		var word: = stage_label("", at + Vector3(0, 0.37, 0.54), 0.0058)
		pad_words.append(word)
		dock_pattern(at, i)
	if map_number < 3:
		var at: = SOUND_MARK if map_number == 1 else FORK_MARK
		aim_plate = Art.cylinder(self, at + Vector3.UP * 0.074, 0.49, 0.033, CUE_DARK)
		launch_hint = stage_label("PULSE HERE" if map_number == 1 else "SPLIT MARK", at + Vector3(0, 0.43, 0.71), 0.0056)
		if map_number == 1:
			route_chevrons(SOUND_MARK + Vector3.RIGHT * 0.75, SINGLE_PAD[0], HUES[0])
		else:
			route_chevrons(Vector3( - 0.72, 0, 0.48), FORK_PAD[0], HUES[0])
			route_chevrons(Vector3(0.72, 0, 0.48), FORK_PAD[1], HUES[1])
	else:
		mark_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		build_bands()
	if map_number == 2:

		for x in [-3.0, 3.0]:
			Art.box(self, Vector3(x, 0.055, 0.48), Vector3(4.25, 0.054, 0.99), Color("#45314e"))
			Art.box(self, Vector3(x, 0.055, 1.13), Vector3(3.35, 0.054, 0.07), Color("#b38875"))

	elif map_number == 1:
		for x in [-4.8, -1.23, 1.73]:
			Art.box(self, Vector3(x, 0.067, 0.21), Vector3(0.67, 0.028, 0.055), Color("#b88978"))

func stage_label(line: String, at: Vector3, pixel: float) -> Label3D:
	var tag: = Label3D.new()
	add_child(tag)
	tag.position = at
	tag.font_size = 48
	tag.pixel_size = pixel
	tag.outline_size = 9
	tag.outline_modulate = CUE_DARK
	tag.modulate = CUE_LIT
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.text = line
	return tag

func dock_pattern(at: Vector3, index: int) -> void :
	for j in range(index + 1):
		Art.box(self, at + Vector3((float(j) - float(index) * 0.5) * 0.19, 0.061, - 0.66), Vector3(0.11, 0.028, 0.22), HUES[index])
	var ring: = TorusMesh.new()
	ring.inner_radius = 0.64
	ring.outer_radius = 0.685
	ring.rings = 24
	ring.ring_segments = 6
	Art.shape(self, ring, at + Vector3.UP * 0.076, HUES[index], 0.27)

func route_chevrons(a: Vector3, b: Vector3, color: Color) -> void :
	var dir: = (b - a).normalized()
	var yaw: = atan2(dir.x, dir.z)
	for i in range(1, 5):
		var n: = Node3D.new()
		add_child(n)
		n.position = a.lerp(b, i / 5.0) + Vector3(0, 0.089, 0.35)
		n.rotation.y = yaw
		for side in [-1, 1]:
			var t: = Art.box(n, Vector3(side * 0.1, 0, 0), Vector3(0.052, 0.026, 0.247), color.darkened(0.19))
			t.rotation.y = - side * 0.82

func build_bands() -> void :
	for i in range(3):
		var x: = (-1.0 + i) * 2.0
		var rail: = Node3D.new()
		add_child(rail)
		rail.position = Vector3(x, 0.08, -2.71)
		for j in range(5):
			Art.box(rail, Vector3((j - 2) * 0.145, 0, 0), Vector3(0.1, 0.055, 0.23), HUES[i], 0.35)
		rail_arms.append(rail)
		for wing in [-1, 1]:
			festival_art.guest(Vector3(wing * (2.31 + i * 1.33), 0.45, -3.71), HUES[i], i + 7)
	for x in [-2.13, 2.13]:
		Art.cylinder(self, Vector3(x, 0.86, -3.1), 0.068, 1.72, CUE_DARK)
		Art.oval(self, Vector3(x, 1.8, -3.08), Vector3(0.32, 0.34, 0.24), CUE_LIT, 0.28, 0.36)

func make_ui() -> void :
	super.make_ui()
	next_button.text = ["Next: Parade Fork", "Next: The Grandstand", "Next: Sorting Pen"][map_number - 1]
	for c in actions.get_children():
		if c is Button and c.text == "Cyber District": c.hide()
	aim_tip = Label.new()
	aim_tip.add_theme_font_size_override("font_size", 17)
	aim_tip.add_theme_color_override("font_color", CUE_READY)
	aim_tip.add_theme_color_override("font_outline_color", CUE_DARK)
	aim_tip.add_theme_constant_override("outline_size", 8)
	aim_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	aim_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(aim_tip)
	hud.move_child(aim_tip, 2)
	for c in actions.get_children():
		if c is Button and c.text.begins_with("Retry"): retry_touch = c
		if c is Label: device_hint = c
	get_viewport().size_changed.connect(fit_festival_hud)
	fit_festival_hud()

func fit_festival_hud() -> void :
	var dims: = get_viewport().get_visible_rect().size
	compact = dims.x < 650 or dims.x / maxf(1.0, dims.y) < 1.1
	var head: = hud.get_child(0) as Label
	head.add_theme_font_size_override("font_size", 16 if compact else 23)
	score.add_theme_font_size_override("font_size", 16 if compact else 25)
	score.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if compact else TextServer.AUTOWRAP_OFF
	status.add_theme_font_size_override("font_size", 15 if compact else 20)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	aim_tip.add_theme_font_size_override("font_size", 14 if compact else 17)
	for word in pad_words: word.pixel_size = 0.0088 if compact else 0.0058
	kick_button.text = "Pulse" if compact else "Shockwave  [E]"
	kick_button.custom_minimum_size = Vector2(80 if compact else 132, 54)
	retry_touch.text = "Retry" if compact else "Retry  [R]"
	retry_touch.custom_minimum_size = Vector2(69 if compact else 132, 54)
	device_hint.visible = not compact
	fit_festival_actions()

func fit_festival_actions() -> void :
	if not is_instance_valid(retry_touch): return
	kick_button.visible = not compact or not complete
	motion_button.text = ("Motion low" if fixed_camera else "Motion on") if compact else ("Camera: off" if fixed_camera else "Camera: on")

	if not next_button.text.begins_with("Continue"):
		next_button.text = "Next map" if compact else ["Next: Parade Fork", "Next: The Grandstand", "Next: Sorting Pen"][map_number - 1]

func _physics_process(delta: float) -> void :
	if not allowed: return
	super._physics_process(delta)
	if finale_pulsed and not unlocked and concert_age >= 0.0:
		concert_age += delta
		for i in range(rail_arms.size()):
			rail_arms[i].position.y = 0.08 + smoothstep(0.03 * i, SHOW_BUILD, concert_age) * 0.21
		if concert_age >= SHOW_BUILD:
			festival_art.marquee.text = "ON THE BEAT!" if clean_show else "FESTIVAL FINALE"
			if not fixed_camera:
				fx.fire(Vector3(-3.7, 1.07, -2.95), 12, 1.25, false)
				fx.fire(Vector3(3.7, 1.07, -2.95), 12, 1.25, false)
	if pulses > 0 and not unlocked and not finale_pulsed:
		pulse_time += delta
		if pulse_time > 2.7 and not missed_this_shot:
			for i in range(stage_drums.size()):
				var body: = stage_drums[i]
				if locked[i] or body.linear_velocity.length() > 0.24 or body.position.distance_to(drum_layout()[i]) < 0.22: continue
				body.linear_velocity = Vector3.ZERO
				body.angular_velocity = Vector3.ZERO
				body.position = drum_layout()[i]
				returned_drums += 1
				missed_this_shot = true
			if missed_this_shot:
				wasted_attempts += 1
				status.text = "Missed drum reset. Matched pads stay locked. Adjust your angle."
	refresh_guidance()
	fit_festival_actions()

func restart() -> void :
	pass_saved = false
	finale_pulsed = false
	concert_age = -1.0
	clean_show = false
	fork_pair = false
	wasted_attempts = 0
	returned_drums = 0
	missed_this_shot = false
	last_hint = ""
	pulse_time = 0.0
	for n in rail_arms: n.position.y = 0.08
	super.restart()
	if is_instance_valid(mark_center):
		(mark_center.material_override as StandardMaterial3D).emission_enabled = false
	status.text = ["Use the marked spot behind drum I. Match its number on the pad.", "Center your pulse between drums I and II so they split left and right.", "Match the three drums, then pulse from the stage mark. Four clean pulses earn the Encore mark."][map_number - 1]
	refresh_guidance()

func kick() -> void :
	if not allowed or complete or unlocked or cooldown > 0.0: return
	if map_number == 3 and locked.count(true) == 3 and not unlocked and cooldown <= 0.0:
		if Vector2(player.position.x - STAGE_MARK.x, player.position.z - STAGE_MARK.z).length() > 0.62:
			wasted_attempts += 1
			status.text = "All three pads are live. Stand on the stage mark for the final pulse."
			return
		finale_pulsed = true
		pulses += 1
		clean_show = wasted_attempts == 0 and pulses == MAX_ENCORE_PULSES
		concert_age = 0.0
		mark_label.text = "STAGE LIVE"
		status.text = "Stage wired. The grandstand is lighting up."
		cooldown = 0.5
		snort_pose("pulse")
		shockwave_readout.strike(player.position, RANGE, fixed_camera)
		var material: = mark_center.material_override as StandardMaterial3D
		material.emission = HUES[2]
		material.emission_enabled = true
		material.emission_energy_multiplier = 0.58
		festival_art.react(-1, player.position.x)
		play_sound(3)
		return
	var before: = pulses
	super.kick()
	if pulses == before:
		wasted_attempts += 1
	else:
		pulse_time = 0.0
		missed_this_shot = false
		if map_number == 2 and num_hits == 2:
			fork_pair = true

func refresh_guidance() -> void :
	if not is_instance_valid(aim_tip): return
	for i in range(pad_words.size()):
		pad_words[i].text = (marker_symbols[i] + (" ✓" if locked[i] else "")) if compact else ("SET" if locked[i] else "OPEN") + " " + marker_symbols[i]
	var text_line: = ""
	if not unlocked and is_instance_valid(aim_plate):
		var aim_loc: = SOUND_MARK if map_number == 1 else FORK_MARK
		var offset: = Vector2(aim_loc.x - player.position.x, aim_loc.z - player.position.z).length()
		var both: = map_number == 2 and fork_aligned()
		var mat: = aim_plate.material_override as StandardMaterial3D
		mat.emission_enabled = offset < 0.63 or both
		mat.emission = CUE_READY
		mat.emission_energy_multiplier = 0.59
		if map_number == 1:
			text_line = "IN LINE · PULSE" if offset < 0.48 else "START BEHIND DRUM I"
		else:
			text_line = "BOTH LANES LINED UP" if both else "LINE UP BOTH DRUMS FROM THE SPLIT MARK"
	if map_number == 3:
		if not finale_pulsed and locked.count(true) == 3:
			var in_pos: = Vector2(player.position.x - STAGE_MARK.x, player.position.z - STAGE_MARK.z).length() < 0.62
			mark_label.text = "PULSE NOW" if in_pos else "STAGE READY"
			text_line = "STAGE READY · STEP ON MARK" if not in_pos else "FINAL PULSE · ON MARK"
		elif not unlocked:
			text_line = "ENCORE · FOUR CLEAN PULSES" if wasted_attempts == 0 else "NORMAL CLEAR IS STILL OPEN"
		elif clean_show:
			text_line = "ENCORE READY · COLLECT TO SAVE"
		if complete and ledger.festival_encore:
			text_line = "ENCORE MARK SAVED"
	if complete and map_number == 3 and clean_show and ledger.festival_encore:
		festival_art.marquee.text = "ENCORE MARK EARNED"
	if text_line != last_hint or aim_tip.text != text_line:
		last_hint = text_line
		aim_tip.text = text_line
		aim_tip.visible = not text_line.is_empty()

func fork_aligned() -> bool:
	if locked.count(true) > 0: return false
	for i in range(2):
		var part: = stage_drums[i]
		var heading: = Vector2(part.position.x - player.position.x, part.position.z - player.position.z)
		var expected: = Vector2(pad_layout()[i].x - part.position.x, pad_layout()[i].z - part.position.z)
		if heading.length() < 0.25 or heading.length() > RANGE or heading.normalized().dot(expected.normalized()) < 0.987: return false
	return true

func turn_pad_on(i: int) -> void :
	super.turn_pad_on(i)
	if map_number == 3 and locked.count(true) == 3:
		festival_art.marquee.text = "STAGE READY"

func festival_ready_for_pickup() -> bool:
	return locked.count(true) == drum_layout().size() and (map_number < 3 or (finale_pulsed and concert_age >= SHOW_BUILD))

func festival_pickup_text() -> String:
	if map_number == 2 and fork_pair: return "One pulse split both lanes. Collect the stage pass."
	return "Drum matched. Collect the stage pass." if map_number < 3 else ("Encore ready. Collect the core to save the mark." if clean_show else "Final pulse uncaged the core. Collect it by the stage.")

func festival_clear_text() -> String:
	if map_number == 3 and clean_show: return "Encore mark earned. Festival core recovered."
	return "Festival core recovered. All three maps clear." if map_number == 3 else "Stage pass recovered."

func record_festival_clear() -> Error:
	var code: Error = ledger.record_festival_encore() if map_number == 3 and clean_show else ledger.record_clear("festival", map_number)
	pass_saved = code == OK
	return code

func open_scrapyard() -> void :
	if not pass_saved: return
	if map_number == 1 and ledger.can_enter("festival", 2):
		get_tree().change_scene_to_file("res://parade_fork.tscn")
	elif map_number == 2 and ledger.can_enter("festival", 3):
		get_tree().change_scene_to_file("res://grandstand.tscn")
	elif map_number == 3 and ledger.can_enter("scrapyard", 1):
		get_tree().change_scene_to_file("res://sorting_pen.tscn")

func update_hud() -> void :
	if compact:
		score.text = "05 · FESTIVAL / %d OF 3\n%s · %d/%d SET · %d PULSES" % [map_number, ["SOUNDCHECK", "PARADE FORK", "GRANDSTAND"][map_number - 1], locked.count(true), drum_layout().size(), pulses]
	else:
		score.text = "05 · FESTIVAL  /  %d OF 3\n%s  ·  %d/%d MATCHED  ·  %d PULSES" % [map_number, ["SOUNDCHECK", "PARADE FORK", "THE GRANDSTAND"][map_number - 1], locked.count(true), drum_layout().size(), pulses]
	next_button.visible = pass_saved
