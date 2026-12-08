extends "res://game/underground.gd"
const Artist = preload("res://game/nibbles_actor.gd")
const Ledger = preload("res://game/chapter_progress.gd")
const TITLES: = ["FIRST BURROW", "TWO-MOUTH TUNNEL", "PUMP STATION"]
const FIRST_IN: Array[Vector3] = [Vector3(-4.63, 0, - 0.55)]
const FIRST_OUT: Array[Vector3] = [Vector3(1.25, 0, - 0.05)]
const FIRST_BENDS: Array[Vector3] = [Vector3(-2.85, 0, - 0.84), Vector3( - 0.47, 0, 0.27)]
const DOUBLE_IN: Array[Vector3] = [Vector3(-5.0, 0, 1.95), Vector3(0.13, 0, -2.49)]
const DOUBLE_OUT: Array[Vector3] = [Vector3(-1.1, 0, 1.22), Vector3(5.1, 0, -1.91)]
const DOUBLE_BENDS: Array[Vector3] = [Vector3(-3.95, 0, 1.61), Vector3(-2.19, 0, 1.38), Vector3(1.67, 0, -2.74), Vector3(3.72, 0, -1.72)]
const SWITCHES: Array[Vector3] = [Vector3( - 0.46, 0, 2.92), Vector3(5.3, 0, - 0.44)]
const RELAY_WINDOW: = 6.8
@export_range(1, 3) var map_number: = 1
var ledger: RefCounted
var allowed: = false
var pass_saved: = false
var switch_changed: Array[bool] = [false, false]
var handle: Array[MeshInstance3D] = []
var sluice: Node3D
var sluice_hull: CollisionShape3D
var relay_left: = 0.0
var expired_attempts: = 0
var lift_clock: = -1.0
var lift: Node3D
var lift_core: MeshInstance3D
var seen_ore: = false
var sculpt: Node3D
var entry_pose: Node3D
var entry_clock: = 0.0
var portal_states: Array[Label3D] = []
var path_steps: Array[Array] = []
var path_cursor: Label3D
var relay_meter: ProgressBar
var clean_route: = false
var compact_mine: = false
var retry_touch: Button
var touch_hint: Label
var motion_button: Button
var direction_banner: Label
var mine_secondary_actions: HBoxContainer
var conduit_lens: Array[MeshInstance3D] = []
var glowing_conduit: = 0

func _ready() -> void :
	ledger = Ledger.new()
	allowed = ledger.open() == OK and ledger.can_enter("underground", map_number)
	super._ready()
	if not allowed:
		kick_button.disabled = true
		status.text = "Clear the previous map before entering the mine."

func mine_entries() -> Array[Vector3]:
	if map_number == 1: return FIRST_IN
	if map_number == 2: return DOUBLE_IN
	return ENTRY

func mine_exits() -> Array[Vector3]:
	if map_number == 1: return FIRST_OUT
	if map_number == 2: return DOUBLE_OUT
	return EXIT

func mine_bends() -> Array[Vector3]:
	if map_number == 1: return FIRST_BENDS
	if map_number == 2: return DOUBLE_BENDS
	return super.mine_bends()

func mine_wall_positions() -> Array:
	if map_number == 1: return [-1.75]
	if map_number == 2: return [-3.0, 2.55]
	return WALL_X

func mine_spawn() -> Vector3:
	if map_number == 2: return Vector3(-6.17, 0.6, 0.77)
	return START_NIBBLES

func mine_goal() -> Vector3:
	if map_number == 1: return Vector3(5.35, 0.69, 0.55)
	if map_number == 2: return Vector3(6.0, 0.69, 1.9)
	return GOAL

func uses_mill() -> bool:
	return map_number == 3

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
	entry_pose = Artist.new()
	add_child(entry_pose)
	entry_pose.hide()

func reset_performance() -> void :
	pig.position.y = 0
	sculpt.position.y = 0.03 - player.position.y
	sculpt.reset_pose()
	entry_clock = 0
	entry_pose.hide()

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

func play_clear() -> void :
	if not fixed_view:
		sculpt.action(&"Celebrate", 1.12)

func on_dive(i: int) -> void :
	if fixed_view: return
	entry_pose.position = mine_entries()[i] + Vector3.UP * 0.03
	entry_pose.rotation = pig.rotation
	entry_pose.action(&"Dive", 0.24)
	entry_pose.animator.speed_scale = 2.22
	entry_pose.show()
	entry_clock = 0.24

func on_surface(i: int, far: bool) -> void :
	entry_clock = 0
	entry_pose.hide()
	if not fixed_view:
		var c: = route[i]
		var len: = c.get_baked_length()
		var d: = c.sample_baked(len) - c.sample_baked(len - 0.2) if far else c.sample_baked(0.0) - c.sample_baked(0.2)
		pig.rotation.y = atan2(d.x, d.z)
		sculpt.action(&"Surface", 0.56)

func signpost(parent: Node3D, position_at: Vector3, words: String, tint: Color) -> Label3D:
	var sign: = Label3D.new()
	parent.add_child(sign)
	sign.position = position_at
	sign.text = words
	sign.modulate = tint
	sign.font_size = 60
	sign.pixel_size = 0.0063
	sign.outline_size = 14
	sign.no_depth_test = true
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	return sign

func make_room() -> void :
	super.make_room()
	dress_glowroot()
	for i in range(route.size()):
		portal_states.append(signpost(self, mine_entries()[i] + Vector3(0, 0.67, - 0.14), "", Color("#ffdec1")))
		var dots: Array[MeshInstance3D] = []
		var c: = route[i]
		var span: = c.get_baked_length()
		var count: = int(floorf(span / 0.52))
		for n in range(1, count + 1):
			var s: = span * n / (count + 1.0)
			var point: = c.sample_baked(s)
			var d: = c.sample_baked(minf(span, s + 0.13)) - c.sample_baked(maxf(0.0, s - 0.13))
			var forward: = d.normalized()
			var side: = Vector3( - forward.z, 0, forward.x)
			for k in [-1.0, 1.0]:
				var dash: = Art.box(self, point + Vector3.UP * 0.132 + side * k * 0.083, Vector3(0.073, 0.03, 0.235), AMBER, 0.28)
				dash.rotation.y = atan2(d.x, d.z) + k * 0.7
				dash.hide()
				dots.append(dash)
		path_steps.append(dots)
	var beacon: = Art.oval(burrow_marker, Vector3(0, 0.134, 0), Vector3(0.48, 0.15, 0.35), AMBER, 0.32, 0.83)
	beacon.name = "LiveBurrowBeacon"
	path_cursor = signpost(burrow_marker, Vector3(0, 0.54, 0.19), "", Color("#fff6df"))
	label_at(TITLES[map_number - 1], Vector3(-4.62, 1.87, -4.1), AMBER)
	if map_number <= 2:
		var pass_mesh: = BoxMesh.new()
		pass_mesh.size = Vector3(0.31, 0.4, 0.18)
		core.mesh = pass_mesh
		core.scale = Vector3.ONE
	if map_number == 1:
		sluice = Node3D.new()
		add_child(sluice)
		sluice.position = Vector3(3.41, 0, 0.55)

		var wicket: = StaticBody3D.new()
		sluice.add_child(wicket)
		wicket.position.y = 0.57
		var shape: = BoxShape3D.new()
		shape.size = Vector3(0.29, 1.18, 2.14)
		collider(wicket, shape)
		sluice_hull = wicket.get_child(0) as CollisionShape3D
		for z in [-1.02, - 0.68, - 0.34, 0.0, 0.34, 0.68, 1.02]:
			Art.box(sluice, Vector3(0, 0.54, z), Vector3(0.17, 1.1, 0.07), BRONZE, 0.29)
		Art.box(sluice, Vector3(0, 1.04, 0), Vector3(0.2, 0.14, 2.26), SHALE)
		label_at("SLUICE", Vector3(3.38, 1.12, 2.02), AMBER)
	elif map_number == 2:
		for i in range(2):
			var at: = SWITCHES[i]
			Art.cylinder(self, at + Vector3.UP * 0.13, 0.44, 0.23, SHALE)
			Art.cylinder(self, at + Vector3.UP * 0.27, 0.31, 0.1, TUNNEL)
			handle.append(Art.box(self, at + Vector3.UP * 0.48, Vector3(0.12, 0.32, 0.12), BRONZE, 0.32))
			label_at("SWITCH " + str(i + 1), at + Vector3(0, 0.25, 0.61), AMBER)
	else:
		lift = Node3D.new()
		add_child(lift)
		Art.box(lift, Vector3(0, - 0.19, 0), Vector3(0.92, 0.16, 0.91), BRONZE, 0.35)
		lift_core = Art.oval(lift, Vector3.ZERO, Vector3(0.45, 0.64, 0.45), AMBER, 0.28, 0.89)
		for x in [ - 0.65, 0.65]:
			Art.box(self, GOAL + Vector3(x, 0.22, 0.17), Vector3(0.12, 1.8, 0.119), BRONZE, 0.35)
		label_at("CORE LIFT", GOAL + Vector3(0, 1.08, 0.5), AMBER)

func dress_glowroot() -> void :

	var rock: = Color("#373749")
	var bore_dark: = Color("#242d3f")
	for i in range(22):
		var x: = -7.56 + float(i) * 0.7
		var h: = 1.25 + float(posmod(i * 13, 8)) * 0.14
		var cut: = PrismMesh.new()
		cut.size = Vector3(0.89, h, 0.93)
		var slab: = Art.shape(self, cut, Vector3(x, h * 0.52, -4.51), rock.lightened(float(i % 4) * 0.073), 0.85)
		slab.rotation.y = float(i % 5) * 0.34
		slab.rotation.z = sin(float(i) * 1.88) * 0.145
	for i in range(4):
		var x: = -6.35 + float(i) * 4.03
		var body: = Node3D.new()
		add_child(body)
		body.position = Vector3(x, 1.28, -3.82)
		Art.box(body, Vector3(0, 0.045, - 0.02), Vector3(0.37, 0.53, 0.25), bore_dark, 0.38)
		Art.oval(body, Vector3(0, 0.025, 0.093), Vector3(0.141, 0.165, 0.082), MINT, 0.31, 0.6)
		var practical: = OmniLight3D.new()
		body.add_child(practical)
		practical.position = Vector3(0, 0.12, 0.59)
		practical.light_color = MINT if i % 2 == 0 else AMBER
		practical.light_energy = 0.53
		practical.omni_range = 3.35
	for i in range(route.size()):
		var at: = mine_entries()[i]
		for z in [ - 0.38, 0.38]:
			for x in [ - 0.38, 0.38]:
				Art.box(self, at + Vector3(x, 0.135, z), Vector3(0.081, 0.1, 0.081), Color("#e5b46c"), 0.47)
	if map_number == 3:

		var a: = RECEIVER + Vector3(0.06, 0.084, - 0.58)
		var b: = GOAL + Vector3(0.26, - 0.596, 0.57)
		var mid: = Vector3(7.12, a.y, a.z)
		var end_mid: = Vector3(7.12, a.y, b.z)
		for segment in [[a, mid], [mid, end_mid], [end_mid, b]]:
			var first: Vector3 = segment[0]
			var last: Vector3 = segment[1]
			var d: = last - first
			var channel: = Art.box(self, (first + last) * 0.5, Vector3(0.16, 0.07, d.length() + 0.14), bore_dark, 0.44)
			channel.rotation.y = atan2(d.x, d.z)
			var count: = maxi(1, int(ceilf(d.length() / 0.39)))
			for i in range(count):
				var p: = first.lerp(last, float(i) / count)
				conduit_lens.append(Art.oval(self, p + Vector3.UP * 0.045, Vector3(0.062, 0.021, 0.062), TUNNEL, 0.25))
		for y in [0.2, 0.53, 1.32]:
			for x in [ - 0.54, 0.54]:
				Art.box(self, GOAL + Vector3(x, y - 0.65, - 0.2), Vector3(0.14, 0.14, 0.18), BRONZE, 0.4)

func make_ui() -> void :
	super.make_ui()
	direction_banner = Label.new()
	direction_banner.name = "BurrowDirection"
	hud.add_child(direction_banner)
	hud.move_child(direction_banner, 2)
	direction_banner.modulate = Color("#ffc681")
	direction_banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	direction_banner.hide()
	for child in actions.get_children():
		if child is Label: touch_hint = child
		if child is Button and child.text.begins_with("Retry"): retry_touch = child
		if child is Button and child.text.begins_with("Motion"):
			motion_button = child
			motion_button.pressed.connect(fit_mine_ui)
	mine_secondary_actions = HBoxContainer.new()
	mine_secondary_actions.name = "MineSecondaryActions"
	mine_secondary_actions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(mine_secondary_actions)
	get_viewport().size_changed.connect(fit_mine_ui)
	fit_mine_ui()

func fit_mine_ui() -> void :
	var dim: = get_viewport().get_visible_rect().size
	var portrait_actions: = dim.x < 540.0
	compact_mine = dim.x < 920.0 or dim.x / maxf(dim.y, 1.0) < 1.1
	var action_row: = mine_secondary_actions if portrait_actions else actions

	for button in [motion_button, next_button]:
		if button.get_parent() != action_row: button.reparent(action_row, false)
	mine_secondary_actions.visible = portrait_actions
	(hud.get_child(0) as Label).add_theme_font_size_override("font_size", 16 if compact_mine else 23)
	score.add_theme_font_size_override("font_size", 16 if compact_mine else 25)
	status.add_theme_font_size_override("font_size", 15 if compact_mine else 20)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	direction_banner.add_theme_font_size_override("font_size", 16 if compact_mine else 22)
	kick_button.custom_minimum_size.x = 77 if compact_mine else 132
	retry_touch.custom_minimum_size.x = 62 if compact_mine else 132
	retry_touch.text = "Retry" if compact_mine else "Retry  [R]"
	touch_hint.visible = not compact_mine
	motion_button.text = ("Motion off" if fixed_view else "Motion on") if compact_mine else ("Motion: off" if fixed_view else "Motion: on")

	if not next_button.text.begins_with("Continue"):
		next_button.text = "Next map" if compact_mine else ["Next: Two-Mouth Tunnel", "Next: Pump Station", "Next: Counterweight Cellar"][map_number - 1]
	last_score = ""
	update_hud()
	refresh_action()

func add_stage_actions() -> void :
	super.add_stage_actions()
	if map_number == 3:
		relay_meter = ProgressBar.new()
		relay_meter.name = "RelayPressure"
		relay_meter.max_value = RELAY_WINDOW
		relay_meter.show_percentage = false
		relay_meter.custom_minimum_size.y = 8
		var track: = StyleBoxFlat.new()
		track.bg_color = Color("#374454")
		var fill: = StyleBoxFlat.new()
		fill.bg_color = Color("#ffc681")
		for style in [track, fill]:
			style.set_corner_radius_all(3)
		relay_meter.add_theme_stylebox_override("background", track)
		relay_meter.add_theme_stylebox_override("fill", fill)
		score.get_parent().add_child(relay_meter)
		score.get_parent().move_child(relay_meter, score.get_index() + 1)
		relay_meter.hide()
	next_button.text = ["Next: Two-Mouth Tunnel", "Next: Pump Station", "Next: Counterweight Cellar"][map_number - 1]
	for c in actions.get_children():
		if c is Button and c.text == "Scrapyard": c.hide()

func open_clockwork() -> void :
	if not pass_saved: return
	if map_number == 1 and ledger.can_enter("underground", 2):
		get_tree().change_scene_to_file("res://two_mouth_tunnel.tscn")
	elif map_number == 2 and ledger.can_enter("underground", 3):
		get_tree().change_scene_to_file("res://pump_station.tscn")
	elif map_number == 3 and ledger.can_enter("clockwork", 1):
		get_tree().change_scene_to_file("res://counterweight_cellar.tscn")

func restart() -> void :
	pass_saved = false
	relay_left = 0.0
	lift_clock = -1.0
	seen_ore = false
	set_conduit(0)
	clean_route = false
	switch_changed = [false, false]
	super.restart()
	for control in handle: control.rotation.z = 0.0
	if is_instance_valid(sluice):
		sluice.position.y = 0
		sluice_hull.set_deferred("disabled", false)
	if is_instance_valid(lift):
		ore_guard.show()
		lift.position = GOAL - Vector3.UP * 1.0
		lift_core.show()
	status.text = ["Burrow at DIG 1. Travel under the wall and surface at UP 1.", "Surface beyond each divider, then flip the numbered switch.", "Two digs earns Clean Run. Surface at both relays before pressure drops."][map_number - 1]

func tunnel_available(i: int) -> bool:
	if map_number == 2 and i == 1 and not switch_changed[0]:
		return false
	return super.tunnel_available(i)

func switch_near() -> int:
	if map_number == 2 and active < 0:
		for j in range(2):
			if mouth_live[j] and not switch_changed[j] and floor_distance(SWITCHES[j]) < 0.65:
				return j
	return -1

func kick() -> void :
	if not allowed or complete or press_guard > 0.0: return
	var which: = switch_near()
	if which >= 0:
		switch_changed[which] = true
		handle[which].rotation.z = - 0.9
		press_guard = 0.22
		play_sound(4)
		if which == 0:
			status.text = "Switch I flipped. The second mouth is ready."
		else:
			reveal_pass("Both switches are live. Collect the tunnel pass.")
		return
	if map_number == 2 and active < 0 and floor_distance(DOUBLE_IN[1]) < 0.6 and not switch_changed[0]:
		status.text = "Flip surface switch I before entering the second tunnel."
		return
	super.kick()

func refresh_action() -> void :
	var words: = "Burrow"
	if switch_near() >= 0: words = "Flip switch"
	elif active >= 0: words = "Surface" if surface_ready() else "To exit"
	var caption: = words if compact_mine else (words + "  [E]" if words != "To exit" else "Go to exit")
	if kick_button.text != caption: kick_button.text = caption

func reveal_pass(s: String) -> void :
	unlocked = true
	core.show()
	status.text = s
	fx.fire(mine_goal(), 13, 1.44, true)
	play_sound(2)

func relay_surfaced(i: int) -> void :
	if map_number == 1:
		lift_clock = 0.0
		status.text = "Far mouth reached. The sluice is rising."
	elif map_number == 2:
		status.text = "On the far side. Walk to switch %s and flip it." % ("I" if i == 0 else "II")
	else:
		if i == 0:
			relay_left = RELAY_WINDOW
			status.text = "Relay I is live. Surface from the second tunnel before it fades."
		else:
			clean_route = digs == 2 and relay_left > 0.0
			relay_left = 0.0
			ore_guard.hide()
			super.relay_surfaced(i)

func ore_received() -> void :
	if lift_clock >= 0.0: return
	lift_clock = 0.0
	seen_ore = true
	ore.linear_velocity = Vector3.ZERO
	ore.freeze = true
	var m: = receiver_light.material_override as StandardMaterial3D
	m.emission = MINT
	m.emission_enabled = true
	m.emission_energy_multiplier = 0.81
	status.text = "Ore reached the receiver. The pump is lifting the core."
	play_sound(4)

func _physics_process(delta: float) -> void :
	if not allowed: return
	super._physics_process(delta)
	if entry_clock > 0.0:
		entry_clock = maxf(0.0, entry_clock - delta)
		entry_pose.visible = entry_clock > 0.0 and not fixed_view
	if map_number == 3 and relay_left > 0.0 and not mouth_live[1]:
		relay_left = maxf(0.0, relay_left - delta)
		if relay_left <= 0.0:
			expired_attempts += 1
			restart()
			status.text = "Relay expired. Try a continuous route from the first mouth. Saved passes kept."
	if lift_clock >= 0.0 and not unlocked:
		lift_clock += delta
		if map_number == 1:
			sluice.position.y = lerpf(0.0, 1.67, smoothstep(0.0, 0.72, lift_clock))
			if lift_clock >= 0.72:
				sluice_hull.set_deferred("disabled", true)
				reveal_pass("Sluice open. Walk through to collect the first tunnel pass.")
		elif map_number == 3:
			set_conduit(conduit_lens.size() if fixed_view else int(ceilf(conduit_lens.size() * clampf(lift_clock / 1.15, 0.0, 1.0))))
			lift.position.y = lerpf(GOAL.y - 1.0, GOAL.y, smoothstep(0.0, 1.15, lift_clock))
			if not fixed_view: wheel.rotate_z(delta * 2.15)
			if lift_clock >= 1.15:
				lift_core.hide()
				reveal_pass("The pump raised the Underground core. Recover it.")
	update_hud()

func set_conduit(target: int) -> void :
	if glowing_conduit == target: return
	for i in range(mini(glowing_conduit, target), maxi(glowing_conduit, target)):
		var active_now: = i < target
		var material: = conduit_lens[i].material_override as StandardMaterial3D
		material.albedo_color = AMBER if active_now else TUNNEL
		material.emission_enabled = active_now
		material.emission = AMBER
		material.emission_energy_multiplier = 0.66
	glowing_conduit = target

func surface_ready() -> bool:
	return active >= 0 and (distance_along < 0.17 or route[active].get_baked_length() - distance_along < 0.17)

func update_guides() -> void :
	for i in range(portal_states.size()):
		var words: = "LOCKED"
		if mouth_live[i]:
			words = "USED"
		elif active == i:
			words = "IN TUNNEL"
		elif tunnel_available(i):
			words = "READY"
		if portal_states[i].text != words:
			portal_states[i].text = words
		var show_path: = active == i
		if path_steps[i].size() > 0 and path_steps[i][0].visible != show_path:
			for dash: MeshInstance3D in path_steps[i]:
				dash.visible = show_path
	direction_banner.visible = active >= 0
	if active >= 0:
		var near_exit: = route[active].get_baked_length() - distance_along < 0.17
		var cue: = "EXIT %d · SURFACE" % [active + 1] if near_exit else ("ENTRY · GO FORWARD" if distance_along < 0.17 else "TO EXIT %d >" % [active + 1])
		if path_cursor.text != cue: path_cursor.text = cue
		var guide: = "EXIT %d READY · PRESS SURFACE" % [active + 1] if near_exit else "TAP UP %d TO FOLLOW THE ARROWS" % [active + 1]
		if direction_banner.text != guide: direction_banner.text = guide
	if is_instance_valid(relay_meter):
		relay_meter.visible = relay_left > 0.0 and not complete
		relay_meter.value = relay_left

func update_hud() -> void :
	update_guides()
	var state: = "BELOW" if active >= 0 else "ABOVE"
	var line: = "%s · %d %s" % [state, digs, "DIG" if digs == 1 else "DIGS"]
	if map_number == 2: line += " · %d/2 SWITCHES" % switch_changed.count(true)
	if map_number == 3 and relay_left > 0.0: line += " · RELAY %.1f s" % relay_left
	if map_number == 3 and complete and ledger.pump_clean_run: line += " · CLEAN RUN"
	var wording: = "07 · UNDERGROUND / %d OF 3\n%s · %s" % [map_number, TITLES[map_number - 1], line]
	if compact_mine: wording = """07 · UNDERGROUND %d/3
%s
%s""" %[map_number, TITLES[map_number - 1], line]
	if wording != last_score:
		score.text = wording
		last_score = wording
	next_button.visible = pass_saved

func mine_clear_message() -> String:
	if map_number != 3: return "Tunnel pass secured."
	return "Clean Run earned. Underground core recovered." if clean_route else "Underground core recovered. All three maps clear."

func record_mine_clear() -> Error:
	var code: Error = ledger.record_pump_clean_run() if map_number == 3 and clean_route else ledger.record_clear("underground", map_number)
	pass_saved = code == OK
	return code
