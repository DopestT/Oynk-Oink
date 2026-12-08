extends "res://game/coffee.gd"

const ShowFX = preload("res://game/show_fx.gd")
const FestivalSet = preload("res://game/festival_set.gd")
const ShockwaveReadout = preload("res://game/shockwave_readout.gd")
const SnortMotion = preload("res://game/snort_motion.gd")
const SnortArt = preload("res://game/snort_art.gd")
const LOOK: = Vector3(0, 0.48, - 0.37)
const HOME: = Vector3(0, 13, 18)
const MIN_FRAME_WIDTH: = 20.0
const MIN_FRAME_HEIGHT: = 11.65
const START: = Vector3(-5.82, 0.6, 0)
const GOAL: = Vector3(6.15, 0.75, -1.65)
const START_DRUM: Array[Vector3] = [Vector3(-3.5, 0.42, -1.16), Vector3(2.8, 0.42, 2.38), Vector3(-2.05, 0.42, 2.53)]
const PADS: Array[Vector3] = [Vector3( - 0.12, 0, -1.16), Vector3(2.8, 0, -1.02), Vector3(-5.4, 0, 2.53)]
const HUES: Array[Color] = [Color("#fcb368"), Color("#68dbd0"), Color("#ef86ca")]
const RANGE: = 2.26
const BASE: = Color("#553648")
var stage_drums: Array[RigidBody3D] = []
var pad_centers: Array[MeshInstance3D] = []
var marker_symbols: Array[String] = ["I", "II", "III"]
var locked: Array[bool] = [false, false, false]
var festival_art: Node3D
var snort_motion: SnortMotion
var shockwave_readout: ShockwaveReadout
var fx: = ShowFX.new()
var show_light: OmniLight3D
var num_hits: = 0
var pulses: = 0
var cooldown: = 0.0
var punch: = 0.0
var fixed_camera: = false
var motion_button: Button
var hud_cache: = ""

func setup_input() -> void :
	super.setup_input()
	if not InputMap.has_action("shockwave"):
		InputMap.add_action("shockwave")
		var event: = InputEventKey.new()
		event.physical_keycode = KEY_E
		InputMap.action_add_event("shockwave", event)

func make_room() -> void :
	make_lighting()
	var env: = get_children().filter( func(n): return n is WorldEnvironment)[0] as WorldEnvironment
	env.environment.background_color = Color("#171322")
	env.environment.ambient_light_color = Color("#d9c1ec")
	env.environment.ambient_light_energy = 0.42
	for n in get_children():
		if n is DirectionalLight3D:
			n.light_energy = 0.95
			n.light_color = Color("#ffe0b1")
	static_box(Vector3(0, - 0.3, 0), Vector3(16, 0.6, 9), BASE)
	for x in range(-7, 8):
		for z in range(-4, 5):
			Art.box(self, Vector3(x, 0.013, z), Vector3(0.974, 0.028, 0.975), BASE.lightened(0.065 if (x + z) % 2 == 0 else 0.027))
	for z in [-4.45, 4.45]:
		static_box(Vector3(0, 0.2, z), Vector3(16, 0.4, 0.22), Color("#382638"))
	for x in [-7.93, 7.93]:
		static_box(Vector3(x, 0.2, 0), Vector3(0.24, 0.4, 9), Color("#382638"))
	festival_art = FestivalSet.new()
	add_child(festival_art)
	festival_art.build()
	for x in range(-7, 8):
		for z in [-3.05, 3.35]:
			Art.box(self, Vector3(x, 0.022, z), Vector3(0.38, 0.013, 0.045), Color("#aa7090"))
	for i in range(pad_layout().size()):
		var spot: = pad_layout()[i]
		Art.cylinder(self, spot + Vector3.UP * 0.022, 0.79, 0.027, HUES[i].darkened(0.19))
		pad_centers.append(Art.cylinder(self, spot + Vector3.UP * 0.038, 0.64, 0.024, Color("#5c5476")))
		var label: = Label3D.new()
		label.text = marker_symbols[i]
		label.pixel_size = 0.011
		label.font_size = 44
		label.outline_size = 4
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.modulate = HUES[i].lightened(0.26)
		add_child(label)
		label.position = spot + Vector3(0, 0.23, - 0.49)
	Art.cylinder(self, GOAL + Vector3(0, - 0.63, 0), 0.63, 0.21, Color("#3e2f61"))
	core = Art.oval(self, GOAL, Vector3(0.62, 0.86, 0.62), GOLD, 0.3, 1.05)
	show_light = OmniLight3D.new()
	show_light.light_color = GOLD
	show_light.omni_range = 6.5
	show_light.light_energy = 0.0
	add_child(show_light)
	show_light.position = GOAL + Vector3.UP * 1.1
	add_child(fx)
	shockwave_readout = ShockwaveReadout.new()
	add_child(shockwave_readout)
	make_player()

func decorate_player() -> void :
	snort_motion = SnortMotion.new(SnortArt.build(pig, hooves))

func reset_snort() -> void :
	snort_motion.reset()

func snort_pose(cue: String) -> void :
	snort_motion.play(cue)

func advance_snort(delta: float, travel: float) -> void :
	snort_motion.advance(delta, travel, fixed_camera)

func make_audio() -> void :
	super.make_audio()
	sounds.append(tone(73.0, 0.25, 1.48))
	sounds.append(tone(261.63, 0.23, 2.0))
	sounds.append(tone(329.63, 0.23, 2.0))
	sounds.append(tone(392.0, 0.23, 2.0))

func add_stage_actions() -> void :
	kick_button.text = "Shockwave  [E]"
	var back: = Button.new()
	back.text = "Cyber District"
	back.focus_mode = Control.FOCUS_NONE
	back.custom_minimum_size.y = 54
	back.pressed.connect( func(): get_tree().change_scene_to_file("res://cyber.tscn"))
	actions.add_child(back)
	actions.move_child(back, 2)
	motion_button = Button.new()
	motion_button.text = "Camera: on"
	motion_button.focus_mode = Control.FOCUS_NONE
	motion_button.custom_minimum_size.y = 54
	motion_button.pressed.connect( func():
		fixed_camera = not fixed_camera
		motion_button.text = "Camera: off" if fixed_camera else "Camera: on")
	actions.add_child(motion_button)
	actions.move_child(motion_button, 3)
	next_button = Button.new()
	next_button.text = "Next: Scrapyard"
	next_button.focus_mode = Control.FOCUS_NONE
	next_button.custom_minimum_size.y = 54
	next_button.hide()
	actions.add_child(next_button)
	actions.move_child(next_button, 3)
	next_button.pressed.connect(open_scrapyard)

func open_scrapyard() -> void :
	if progress.festival_cleared:
		get_tree().change_scene_to_file("res://scrapyard.tscn")

func build_drum(i: int) -> void :
	var d: = RigidBody3D.new()
	d.mass = 1.3
	d.linear_damp = 0.88
	d.axis_lock_angular_x = true
	d.axis_lock_angular_z = true
	d.collision_layer = 4
	d.collision_mask = 5
	d.continuous_cd = true
	var material: = PhysicsMaterial.new()
	material.friction = 0.07
	material.bounce = 0.14
	d.physics_material_override = material
	add_child(d)
	d.position = drum_layout()[i]
	var h: = CylinderShape3D.new()
	h.height = 0.8
	h.radius = 0.37
	collider(d, h)
	Art.cylinder(d, Vector3.ZERO, 0.37, 0.8, HUES[i].darkened(0.28))
	for y in [ - 0.39, 0.36]:
		Art.cylinder(d, Vector3.UP * y, 0.4, 0.085, HUES[i])
	for spoke in range(6):
		var a: = spoke * TAU / 6
		Art.oval(d, Vector3(0.351 * cos(a), 0.015, 0.351 * sin(a)), Vector3(0.086, 0.59, 0.086), Color("#f9dfc1"))
	var tag: = Label3D.new()
	tag.text = marker_symbols[i]
	tag.pixel_size = 0.009
	tag.font_size = 42
	tag.outline_size = 5
	tag.modulate = Color("#fff2eb")
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	d.add_child(tag)
	tag.position = Vector3(0, 0.47, 0)
	stage_drums.append(d)

func set_pad(i: int, active: bool) -> void :
	var m: = pad_centers[i].material_override as StandardMaterial3D
	m.albedo_color = HUES[i] if active else Color("#5c5476")
	m.emission = HUES[i]
	m.emission_enabled = active
	m.emission_energy_multiplier = 0.85

func restart() -> void :
	for d in stage_drums:
		remove_child(d)
		d.queue_free()
	stage_drums.clear()
	for i in range(drum_layout().size()):
		build_drum(i)
		locked[i] = false
		set_pad(i, false)
	player.position = festival_spawn()
	player.velocity = Vector3.ZERO
	pig.rotation.y = PI / 2
	has_goal = false
	pulses = 0
	num_hits = 0
	cooldown = 0.0
	punch = 0.0
	unlocked = false
	complete = false
	core.hide()
	reset_snort()
	festival_art.reset()
	fx.reset()
	shockwave_readout.reset()
	show_light.light_energy = 0.0
	camera.position = HOME
	camera.size = frame_size()
	camera.look_at(LOOK)
	status.text = "Snort: match the drums to their pads."
	update_hud()

func kick() -> void :
	if complete or unlocked or cooldown > 0:
		return
	num_hits = 0
	for i in range(stage_drums.size()):
		if locked[i]:
			continue
		var d: = stage_drums[i]
		var gap: = d.position - player.position
		gap.y = 0
		if gap.length() < 0.25 or gap.length() > RANGE:
			continue
		d.apply_central_impulse(gap.normalized() * 12.1)
		num_hits += 1
	if num_hits == 0:
		snort_pose("miss")
		status.text = "Get near a drum to send it rolling."
		return
	snort_pose("pulse")
	pulses += 1
	cooldown = 0.55
	punch = 0.39
	shockwave_readout.strike(player.position, RANGE, fixed_camera)
	festival_art.react(-1, player.position.x)
	play_sound(3)
	status.text = "Shockwave caught %d drums." % num_hits if num_hits > 1 else "Shockwave!"

func turn_pad_on(i: int) -> void :
	locked[i] = true
	var d: = stage_drums[i]
	d.linear_velocity = Vector3.ZERO
	d.angular_velocity = Vector3.ZERO
	d.freeze = true
	d.position = pad_layout()[i] + Vector3.UP * 0.421
	set_pad(i, true)
	fx.fire(pad_layout()[i] + Vector3.UP * 0.21, 8, 1.25, false)
	festival_art.react(i, pad_layout()[i].x)
	play_sound(4 + i)
	status.text = "Drum %s is on its pad." % marker_symbols[i]

func update_hud() -> void :
	var best: = "  /  BEST %d" % progress.festival_best if progress.festival_best > 0 else ""
	var label: = "05  FESTIVAL FRENZY\nSNORT   /   %d/3 PADS   /   %d PULSES%s" % [locked.count(true), pulses, best]
	if label != hud_cache:
		hud_cache = label
		score.text = hud_cache
	next_button.visible = progress.festival_cleared

func _physics_process(delta: float) -> void :
	if reset_queued or Input.is_action_just_pressed("restart"):
		reset_queued = false
		restart()
	var previous: = player.position
	advance_player(delta)
	var travel: = previous.distance_to(player.position)

	cooldown = maxf(cooldown - delta, 0.0)
	kick_button.disabled = complete or unlocked or cooldown > 0
	if Input.is_action_just_pressed("shockwave"):
		kick()
	if not unlocked:
		for i in range(stage_drums.size()):
			var d: = stage_drums[i]
			if not locked[i] and Vector2(d.position.x, d.position.z).distance_to(Vector2(pad_layout()[i].x, pad_layout()[i].z)) < 0.51:
				turn_pad_on(i)
		if festival_ready_for_pickup():
			unlocked = true
			core.show()
			punch = 1.02
			fx.fire(GOAL + Vector3.UP * 0.28, 30, 2.4, true)
			status.text = festival_pickup_text()
			play_sound(2)
	else:
		core.position.y = GOAL.y + sin(elapsed * 4.5) * 0.15
		core.rotate_y(delta * 2.3)
		if not complete and player.position.distance_to(GOAL) < 0.6:
			complete = true
			core.hide()
			punch = 0.92
			fx.fire(GOAL, 32, 2.65, true)
			play_sound(2)
			var saved: = record_festival_clear()
			festival_art.curtain_call()
			snort_pose("clear")
			status.text = festival_clear_text()
			if saved != OK:
				status.text += " Progress could not be saved."
	advance_snort(delta, travel)
	update_show(delta)
	update_hud()

func frame_size() -> float:
	var viewport_size: = get_viewport().get_visible_rect().size
	var aspect: = maxf(viewport_size.x / maxf(1.0, viewport_size.y), 0.45)
	return maxf(MIN_FRAME_HEIGHT, MIN_FRAME_WIDTH / aspect)

func update_show(delta: float) -> void :
	fx.tick(delta)
	shockwave_readout.advance(delta, fixed_camera)
	punch = maxf(0.0, punch - delta)
	festival_art.animate(delta, fixed_camera)
	show_light.light_energy = lerpf(show_light.light_energy, 2.1 if unlocked else 0.0, minf(delta * 5, 1))
	var zoom: = frame_size()
	if fixed_camera:
		camera.position = HOME
		camera.size = zoom
		camera.look_at(LOOK)
		return
	var aim: = Vector3.ZERO
	if punch > 0.0:
		aim.x = 0.64 if unlocked else clampf(player.position.x * 0.08, - 0.4, 0.4)
		zoom *= 0.975 if unlocked else 0.99
	camera.position = camera.position.lerp(HOME + aim, minf(delta * 6, 1))
	camera.size = lerpf(camera.size, zoom, minf(delta * 6, 1))
	camera.look_at(camera.position - HOME + LOOK)


func drum_layout() -> Array[Vector3]:
	return START_DRUM

func pad_layout() -> Array[Vector3]:
	return PADS

func festival_spawn() -> Vector3:
	return START

func festival_ready_for_pickup() -> bool:
	return locked.count(true) == 3

func festival_pickup_text() -> String:
	return "All pads linked. Recover the core."

func festival_clear_text() -> String:
	return "Expert clear! Three pulses." if pulses == 3 else "Festival Frenzy cleared!"

func record_festival_clear() -> Error:
	return progress.record_festival(pulses) if not "--test" in OS.get_cmdline_user_args() else OK
