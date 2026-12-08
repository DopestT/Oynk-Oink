extends "res://game/service_alley.gd"

const KITCHEN_START: = Vector3(-4.83, 0.36, - 0.81)
const PEDESTAL: = Vector3(5.24, 0.7, 1.99)
const MASS_SPOT: = Vector3(0.55, 0.27, - 0.81)
const DOCK: = Vector3(3.75, 0.27, - 0.81)
const PLATE_HEIGHT: = 0.057
const TRACK_SOURCE: = Vector3(3.74, 1.31, - 0.07)
const TRACK_END: = Vector3(5.22, 1.31, 1.6)
const EXPRESS_MARK: = Vector3( - 0.63, 0, 0.24)
const WINDOW_OPEN: = 0.13
const WINDOW_CLOSE: = 0.89
const EXPRESS_TRAVEL_LIMIT: = 0.52
const STANDARD_TRAVEL: = 2.18
const EXPRESS_TRAVEL: = 0.94
const RushSet = preload("res://game/morning_rush_set.gd")
const RushPayoff = preload("res://game/morning_rush_payoff.gd")
const DARK_BRASS: = Color("#4e3940")
const CREAM: = Color("#ffe4b0")
const EXPRESS_TEAL: = Color("#88edd5")
var rush_set: Node3D
var payoff: Node3D
var cabin: Node3D
var wheels: Array[Node3D] = []
var switch_plate: MeshInstance3D
var switch_flag: Node3D
var signal_label: Label3D
var kiosk_lamp: MeshInstance3D
var cargo: Node3D
var rail_sound: AudioStreamPlayer
var rail_elapsed: = 0.0
var rail_tie: = -1
var ride_blend: = 0.0
var on_switch: = false
var express_active: = false
var dock_clamped: = false
var previous_fallen: = 0
var counterweight: RigidBody3D
var drum_pad: MeshInstance3D
var trolley: Node3D
var travel: = -1.0
var fallen: = 0
var completed_save: = false

func map_number() -> int:
	return 3

func make_room() -> void :
	make_lighting()
	var world: WorldEnvironment = get_children().filter( func(n): return n is WorldEnvironment)[0]
	world.environment.background_color = Color("#15242e")
	world.environment.ambient_light_color = Color("#c9d5f3")
	world.environment.ambient_light_energy = 0.39
	var key: DirectionalLight3D = get_children().filter( func(n): return n is DirectionalLight3D)[0]
	key.light_energy = 0.77
	light_pool(Vector3(-4.6, 3.0, -2.15), Color("#ffc382"), 0.26, 4.8)
	light_pool(Vector3(4.8, 2.88, 1.48), Color("#a7e6e3"), 0.31, 4.2)
	surface(Vector3(0, - 0.25, 0), Vector3(13.9, 0.5, 7.05), Color("#c3967f"))
	for z in [-3.45, 3.45]:
		surface(Vector3(0, 0.225, z), Vector3(13.9, 0.45, 0.16), WALL)
	for x in [-6.91, 6.91]:
		surface(Vector3(x, 0.225, 0), Vector3(0.16, 0.45, 7.05), WALL)
	for i in range(12):
		var x: = -6.37 + i * 1.16
		for j in range(6):
			var z: = -2.9 + j * 1.16
			var inside: = x < 1.0 or z < 0
			var clay: = Color("#ca9375").lightened(0.048 * ((i + j) % 3)) if inside else Color("#616375").lightened(0.046 * ((i * 5 + j) % 3))
			Art.box(self, Vector3(x, 0.019, z), Vector3(1.11, 0.038, 1.11), clay)

	for x in [-5.6, -4.1, -2.58, -1.06, 0.46]:
		Art.box(self, Vector3(x, 0.68, -2.76), Vector3(1.42, 1.33, 1.16), Color("#854f4b"))
		Art.box(self, Vector3(x, 1.37, -2.76), Vector3(1.48, 0.16, 1.22), Color("#f5c196"))
		Art.box(self, Vector3(x, 0.67, -2.17), Vector3(1.16, 0.72, 0.057), Color("#583a44"))
		Art.box(self, Vector3(x, 0.79, -2.12), Vector3(0.37, 0.04, 0.055), RAIL)
		for dx in [ - 0.39, 0.39]:
			Art.box(self, Vector3(x + dx, 0.73, -2.118), Vector3(0.035, 0.55, 0.04), DARK_BRASS)
		for dx in [ - 0.24, 0.0, 0.24]:
			Art.cylinder(self, Vector3(x + dx, 1.49, -2.68), 0.065, 0.13, CREAM)
		Art.box(self, Vector3(x, 1.28, -2.142), Vector3(1.28, 0.052, 0.04), GOLD)
	surface(Vector3( - 0.72, 0.35, 0.89), Vector3(2.05, 0.7, 0.24), Color("#8e5860"))
	surface(Vector3( - 0.72, 0.35, 2.51), Vector3(2.05, 0.7, 0.24), Color("#8e5860"))
	Art.box(self, Vector3( - 0.7, 0.044, 1.67), Vector3(2.18, 0.063, 1.06), Color("#f2ae77"))
	label_at("KITCHEN", Vector3(-4.24, 2.31, -2.91), 0.0076)
	var pickup_board: = label_at("PICKUP WINDOW", Vector3(4.7, 3.14, 2.81), 0.0083)
	for k in range(5):
		var stripe: = Art.box(self, Vector3(4.16 + k * 0.42, 2.28, 2.68), Vector3(0.3, 0.13, 0.24), CREAM if k % 2 == 0 else TEAL)
		stripe.rotation.x = - 0.14
	for k in range(7):
		Art.box(self, Vector3(-5.89 + k * 0.37, 0.044, - 0.81), Vector3(0.17, 0.02, 0.039), RAIL)
	for zz in [-1.41, - 0.21]:
		Art.box(self, Vector3(-2.64, 0.046, zz), Vector3(3.63, 0.021, 0.038), Color("#ffe5b1"))
	for x in [1.71, 2.42, 3.13, 3.84, 4.56, 5.27, 5.98]:
		Art.box(self, Vector3(x, 0.04, 2.6), Vector3(0.44, 0.024, 0.113), Color("#abb3b3"))
	for p in [Vector3(3.42, 0.05, 1.87), Vector3(6.26, 0.05, 0.6)]:
		Art.box(self, p, Vector3(0.42, 0.02, 0.24), DARK_BRASS, 0.4)
		for j in range(4):
			Art.box(self, p + Vector3( - 0.134 + j * 0.087, 0.018, 0), Vector3(0.033, 0.021, 0.173), RAIL, 0.38)
	for x in [-6.05, -4.28, -2.51, - 0.74, 1.04, 2.82, 4.59, 6.36]:
		Art.box(self, Vector3(x, 0.33, -3.45), Vector3(0.13, 0.63, 0.16), INK, 0.25)
		Art.oval(self, Vector3(x, 0.68, -3.41), Vector3(0.079, 0.097, 0.071), CREAM, 0.2, 0.26)
	for x in [4.08, 5.92]:
		Art.box(self, Vector3(x, 1.25, 3.0), Vector3(0.12, 2.43, 0.16), Color("#774b56"))
	Art.box(self, Vector3(5, 2.22, 3), Vector3(2.06, 0.32, 0.63), Color("#59a59c"))
	Art.box(self, Vector3(5, 0.67, 3), Vector3(2.06, 0.76, 0.61), Color("#657782"))
	kiosk_lamp = Art.oval(self, Vector3(5.02, 2.2, 2.63), Vector3(0.18, 0.18, 0.07), TEAL, 0.32)
	var direction: = TRACK_END - TRACK_SOURCE
	var yaw: = atan2( - direction.z, direction.x)
	var side: = Vector3( - direction.z, 0, direction.x).normalized()
	for track_side in [-1, 1]:
		var track: = Art.box(self, (TRACK_SOURCE + TRACK_END) * 0.5 + side * 0.155 * track_side, Vector3(direction.length(), 0.061, 0.047), RAIL, 0.58)
		track.rotation.y = yaw
	for i in range(8):
		var tie: = Art.box(self, TRACK_SOURCE.lerp(TRACK_END, i / 7.0) - Vector3.UP * 0.046, Vector3(0.072, 0.042, 0.4), DARK_BRASS, 0.34)
		tie.rotation.y = yaw
	for p in [TRACK_SOURCE, TRACK_END]:
		Art.box(self, p - Vector3.UP * 0.61, Vector3(0.11, 1.22, 0.124), INK)
	drum_pad = Art.cylinder(self, Vector3(DOCK.x, PLATE_HEIGHT, DOCK.z), 0.44, 0.068, RAIL)
	surface(Vector3(4.19, 0.24, - 0.81), Vector3(0.13, 0.48, 0.56), RAIL)
	trolley = Node3D.new()
	add_child(trolley)
	trolley.rotation.y = yaw
	cabin = Node3D.new()
	trolley.add_child(cabin)
	Art.box(cabin, Vector3(0, - 0.27, 0), Vector3(0.76, 0.26, 0.54), Color("#216a63"), 0.39)
	Art.box(cabin, Vector3(0, - 0.12, 0), Vector3(0.8, 0.063, 0.57), GOLD, 0.52)
	Art.box(cabin, Vector3(0, - 0.421, 0), Vector3(0.73, 0.045, 0.53), INK, 0.35)
	for ce in [-1, 1]:
		Art.box(cabin, Vector3(0.345 * ce, - 0.259, 0), Vector3(0.04, 0.31, 0.55), RAIL, 0.38)
		Art.oval(cabin, Vector3(0.38 * ce, - 0.233, 0), Vector3(0.037, 0.124, 0.124), CREAM, 0.28, 0.35)
		for de in [-1, 1]:
			var rim: = Node3D.new()
			trolley.add_child(rim)
			rim.position = Vector3(0.26 * ce, 0.074, 0.156 * de)
			var tire: = Art.cylinder(rim, Vector3.ZERO, 0.093, 0.053, INK)
			tire.rotation.x = PI * 0.5
			Art.box(rim, Vector3(0, 0, 0.03), Vector3(0.145, 0.032, 0.019), GOLD, 0.61)
			wheels.append(rim)
	cargo = Node3D.new()
	cabin.add_child(cargo)
	cargo.position.y = - 0.04
	Art.cylinder(cargo, Vector3(0, 0.11, 0), 0.123, 0.21, CREAM)
	Art.cylinder(cargo, Vector3(0, 0.226, 0), 0.13, 0.031, TEAL)
	Art.oval(cargo, Vector3(0, 0.254, 0), Vector3(0.05, 0.037, 0.05), GOLD, 0.32, 0.19)
	build_express()
	Art.cylinder(self, PEDESTAL - Vector3.UP * 0.45, 0.58, 0.48, INK)
	core = Art.oval(self, PEDESTAL, Vector3(0.24, 0.34, 0.24), GOLD, 0.27, 0.65)
	readout = preload("res://game/coffee_readout.gd").new()
	add_child(readout)
	readout.build()
	for tile in readout.plates:
		tile.hide()
	make_player()
	rush_set = RushSet.new()
	rush_set.name = "RushSpectators"
	add_child(rush_set)
	payoff = RushPayoff.new()
	payoff.name = "RushDeliveryReadout"
	add_child(payoff)
	payoff.build(TRACK_SOURCE, TRACK_END, pickup_board)

func light_pool(at: Vector3, c: Color, energy: float, distance: float) -> void :
	var light: = OmniLight3D.new()
	add_child(light)
	light.position = at
	light.light_color = c
	light.light_energy = energy
	light.omni_range = distance
	light.omni_attenuation = 1.25

func build_express() -> void :
	Art.cylinder(self, EXPRESS_MARK + Vector3.UP * 0.035, 0.48, 0.043, INK)
	switch_plate = Art.cylinder(self, EXPRESS_MARK + Vector3.UP * 0.067, 0.408, 0.038, RAIL)
	for xx in [ - 0.27, 0.27]:
		Art.box(self, EXPRESS_MARK + Vector3(xx, 0.081, 0), Vector3(0.054, 0.03, 0.47), CREAM)
	switch_flag = Node3D.new()
	add_child(switch_flag)
	switch_flag.position = EXPRESS_MARK + Vector3(0, 0.55, 0.07)
	Art.box(switch_flag, Vector3(0, - 0.19, 0), Vector3(0.062, 0.56, 0.055), DARK_BRASS, 0.38)
	Art.box(switch_flag, Vector3(0, 0.09, 0), Vector3(0.46, 0.25, 0.065), RAIL, 0.23)
	signal_label = Label3D.new()
	switch_flag.add_child(signal_label)
	signal_label.position = Vector3(0, 0.1, 0.042)
	signal_label.font_size = 58
	signal_label.pixel_size = 0.0024
	signal_label.outline_size = 7
	signal_label.text = "EXPRESS"
	label_at("STEP ON GO", EXPRESS_MARK + Vector3(0, 0.17, 0.68), 0.0054)

func make_audio() -> void :
	super.make_audio()
	rail_sound = AudioStreamPlayer.new()
	add_child(rail_sound)
	rail_sound.stream = rail_click()
	rail_sound.volume_db = -14
	rail_sound.max_polyphony = 3

func rail_click() -> AudioStreamWAV:
	var wave: = AudioStreamWAV.new()
	wave.mix_rate = 22050
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	var samples: = PackedByteArray()
	samples.resize(2556)
	for i in range(1278):
		var t: = i / 22050.0
		var pulse: float = (0.62 * sin(TAU * 182 * t) + 0.22 * sin(TAU * 712 * t) + 0.16 * sin(TAU * 1238 * t)) * exp( - t * 57.0) * minf(1.0, t * 760.0)
		samples.encode_s16(i * 2, int(28000 * pulse))
	wave.data = samples
	return wave

func label_at(word: String, at: Vector3, scale: float) -> Label3D:
	var label: = Label3D.new()
	add_child(label)
	label.position = at
	label.pixel_size = scale
	label.font_size = 54
	label.outline_size = 8
	label.outline_modulate = INK
	label.modulate = CREAM
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.text = word
	return label

func frame_room(delta: float, reset: = false) -> void :
	var viewport_size: = get_viewport().get_visible_rect().size
	var aspect: = maxf(0.45, viewport_size.x / maxf(viewport_size.y, 1.0))
	var x: = 0.0
	if director.motion and dock_clamped and not unlocked:
		x = clampf(trolley.position.x * 0.085, 0.0, 0.51)
	var target: = Vector3(x, 12.0, 15.0)
	camera.position = target if reset else camera.position.lerp(target, 1.0 - exp( - delta * 5.0))
	camera.look_at(Vector3(camera.position.x, 0.2, 0.0))
	camera.size = maxf(10.65, 15.65 / aspect)
	camera.v_offset = 0.15

func _physics_process(delta: float) -> void :
	super._physics_process(delta)
	frame_room(delta)

func spawn_ball() -> void :
	super.spawn_ball()
	ball.position = KITCHEN_START

func reset_weights() -> void :
	for d in dominoes:
		remove_child(d)
		d.queue_free()
	dominoes.clear()
	if is_instance_valid(counterweight):
		remove_child(counterweight)
		counterweight.queue_free()
	for i in range(5):
		var tile: = RigidBody3D.new()
		add_child(tile)
		tile.position = Vector3(-3.02 + float(i) * 0.62, 0.51, - 0.81)
		tile.mass = 0.27
		tile.collision_layer = 4
		tile.collision_mask = 5
		tile.continuous_cd = true
		var hs: = BoxShape3D.new()
		hs.size = Vector3(0.15, 1.01, 0.68)
		collider(tile, hs)
		Art.box(tile, Vector3.ZERO, hs.size, Color("#fdcf81") if i % 2 == 0 else Color("#e69f79"))
		Art.oval(tile, Vector3(0, 0.24, 0.345), Vector3(0.052, 0.053, 0.008), INK)
		dominoes.append(tile)
	ball.collision_mask = 5
	counterweight = RigidBody3D.new()
	counterweight.mass = 0.4
	counterweight.axis_lock_linear_y = true
	counterweight.gravity_scale = 0
	counterweight.linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	counterweight.linear_damp = 0.32
	counterweight.collision_layer = 4
	counterweight.collision_mask = 5
	counterweight.continuous_cd = true
	add_child(counterweight)
	counterweight.position = MASS_SPOT
	var casing: = SphereShape3D.new()
	casing.radius = 0.26
	collider(counterweight, casing)
	Art.oval(counterweight, Vector3.ZERO, Vector3.ONE * 0.26, Color("#b08053"), 0.69)
	Art.oval(counterweight, Vector3(0, 0.14, 0), Vector3(0.14, 0.07, 0.14), GOLD, 0.4)

func restart() -> void :
	pending = false
	winding = false
	fired = false
	attempt = false
	has_goal = false
	kicks = 0
	attempt_failures = 0
	unlocked = false
	complete = false
	visit_saved = false
	completed_save = false
	travel = -1.0
	rail_elapsed = 0.0
	rail_tie = -1
	ride_blend = 0.0
	on_switch = false
	express_active = false
	dock_clamped = false
	previous_fallen = 0
	fallen = 0
	player.position = Vector3(-6.32, 0.6, - 0.81)
	pig.rotation.y = 0.86
	pig.position.y = 0
	actor.position = RIG_ORIGIN
	animator.play("Idle")
	animator.advance(0.0)
	readout.reset()
	fx.reset()
	director.reset()
	fit_delivery()
	frame_room(0.0, true)
	impact.reset()
	spawn_ball()
	reset_weights()
	trolley.position = TRACK_SOURCE
	cabin.rotation = Vector3.ZERO
	cabin.position = Vector3.ZERO
	cargo.show()
	set_express_signal("WAIT", false)
	(kiosk_lamp.material_override as StandardMaterial3D).emission_enabled = false
	rush_set.reset_cast()
	payoff.reset_show()
	core.hide()
	(drum_pad.material_override as StandardMaterial3D).emission_enabled = false
	status.text = "Kick the bean into the row. Optional: step onto Express when GO lights."
	update_hud()

func kick() -> void :
	if travel < 0.0:
		super.kick()

func fire_contact() -> void :
	super.fire_contact()
	if attempt:
		rush_set.watch_strike(ball.position)

func set_express_signal(word: String, lit: bool) -> void :
	if signal_label.text != word:
		signal_label.text = word
		signal_label.modulate = EXPRESS_TEAL if lit else CREAM
	var surface_mat: = switch_plate.material_override as StandardMaterial3D
	surface_mat.emission_enabled = lit
	surface_mat.emission = EXPRESS_TEAL
	surface_mat.emission_energy_multiplier = 0.36

func roll_delivery(delta: float) -> void :
	rail_elapsed += delta
	var was_on: = on_switch
	on_switch = Vector2(player.position.x - EXPRESS_MARK.x, player.position.z - EXPRESS_MARK.z).length() < 0.415
	var go: = rail_elapsed >= WINDOW_OPEN and rail_elapsed <= WINDOW_CLOSE and not express_active and travel < EXPRESS_TRAVEL_LIMIT
	if go and on_switch and not was_on:
		express_active = true
		fx.fire(EXPRESS_MARK, 6, 0.68)
		status.text = "Express caught. The trolley takes the fast route."
		play_sound(1)
	var next_signal: = "SET" if express_active else ("GO" if go else ("WAIT" if rail_elapsed < WINDOW_OPEN else "LOCAL"))
	if next_signal == "GO":

		var remaining: = minf(WINDOW_CLOSE - rail_elapsed, (EXPRESS_TRAVEL_LIMIT - travel) * STANDARD_TRAVEL)
		var tenths: = maxf(1.0, ceil(remaining * 10.0))
		var hint: = "GO · %.1fs left. Step onto Express." % (tenths * 0.1)
		if status.text != hint: status.text = hint
	elif next_signal == "LOCAL" and next_signal != signal_label.text:
		status.text = "Standard delivery on the way. The core is still yours."
	set_express_signal(next_signal, go or express_active)
	ride_blend = move_toward(ride_blend, 1.0 if express_active else 0.0, delta * 5.7)
	travel = minf(1.0, travel + delta / lerpf(STANDARD_TRAVEL, EXPRESS_TRAVEL, ride_blend))
	var pos: = smoothstep(0.0, 1.0, travel)
	trolley.position = TRACK_SOURCE.lerp(TRACK_END, pos)
	var distance: = TRACK_SOURCE.distance_to(trolley.position)
	for w in wheels: w.rotation.z = - distance / 0.093

	var spring: = sin(pos * TAU * 7.0) * sin(pos * PI) * 0.02
	cabin.position.y = spring
	cabin.rotation.x = sin(pos * TAU * 3.0) * sin(pos * PI) * 0.062
	cabin.rotation.z = sin(pos * TAU) * 0.105
	var tie: = mini(7, int(pos * 8.0))
	if tie > rail_tie:
		rail_tie = tie
		rail_sound.pitch_scale = 0.93 + float(tie % 3) * 0.088
		rail_sound.play()
	rush_set.follow_delivery(trolley.position)
	payoff.follow_route(pos, express_active)
	if travel >= 1.0:
		unlocked = true
		core.show()
		cargo.hide()
		var lamp: = kiosk_lamp.material_override as StandardMaterial3D
		lamp.emission_enabled = true
		lamp.emission = EXPRESS_TEAL
		lamp.emission_energy_multiplier = 0.52
		payoff.delivery_arrived(express_active)
		rush_set.cheer(PEDESTAL, false)
		fx.fire(PEDESTAL, 17, 1.28)
		rail_sound.pitch_scale = 0.69
		rail_sound.play()
		play_sound(2)
		status.text = ("Express delivery. Collect the core to bank the mark." if express_active else "Delivery arrived. Collect the core at the pickup window.")

func step_goal(delta: float) -> void :
	if attempt and travel < 0.0:
		elapsed_shot += delta
		fallen = 0
		for tile in dominoes:
			if tile.global_transform.basis.y.dot(Vector3.UP) < 0.68: fallen += 1
		payoff.set_chain(fallen)
		rush_set.follow_chain(ball.position if fallen < 3 else counterweight.position)
		if fallen > previous_fallen:
			previous_fallen = fallen
			if fallen < 5:
				rail_sound.pitch_scale = 1.42 + fallen * 0.12
				rail_sound.play()
		if fallen == dominoes.size() and counterweight.position.distance_to(DOCK) < 0.48 and counterweight.linear_velocity.x > 0.15:
			travel = 0.0
			attempt = false
			dock_clamped = true
			on_switch = Vector2(player.position.x - EXPRESS_MARK.x, player.position.z - EXPRESS_MARK.z).length() < 0.415
			var mat: = drum_pad.material_override as StandardMaterial3D
			mat.emission_enabled = true
			mat.emission = TEAL
			mat.emission_energy_multiplier = 0.55
			fx.fire(DOCK, 12, 1.1)
			play_sound(1)
			status.text = "Counterweight seated. Express opens on GO."
		elif elapsed_shot > 5.4:
			attempt = false
			attempt_failures += 1
			spawn_ball()
			reset_weights()
			rush_set.react_miss(KITCHEN_START)
			fallen = 0
			previous_fallen = 0
			payoff.reset_show()
			status.text = "Kitchen reset. Aim through the center of tile I."
	if travel >= 0.0 and not unlocked: roll_delivery(delta)
	if unlocked and player.position.distance_to(PEDESTAL) < 0.62:
		if completed_save: return
		var code: Error = OK
		if not no_save:
			code = ledger.record_morning_express() if express_active else ledger.record_clear("coffee", 3)
		if code != OK:
			status.text = "Could not save the core. Step out of the pickup area and retry."
			completed_save = true
			return
		complete = true
		visit_saved = true
		core.hide()
		payoff.pickup_banked(express_active)
		rush_set.cheer(PEDESTAL, true)
		status.text = "Express mark earned. Coffee core recovered." if express_active else "Coffee core recovered. Retry to chase the Express mark."
	elif unlocked:
		completed_save = false

func fit_delivery() -> void :
	super.fit_delivery()
	var heading: = hud.get_child(0) as Label
	heading.text = "OINKOYNK" if get_viewport().get_visible_rect().size.x < 360 else "OINKOYNK  /  CHAIN REACTION"
	update_hud()

func update_hud() -> void :
	var width: = get_viewport().get_visible_rect().size.x
	var compact: = width < 620
	var marker: = " · EXPRESS ✓" if ledger.morning_express else ""
	var title: = "01 · COFFEE    /    3 OF 3\nMORNING RUSH  ·  %d/5 TILES  ·  %d KICKS%s" % [fallen, kicks, marker]
	if compact:
		var separator: = "\n" if width < 360 else "  ·  "
		title = "01 · COFFEE  /  3 OF 3\nMORNING RUSH%s%d/5 TILES" % [separator, fallen]
		if ledger.morning_express:
			title += "\nEXPRESS ✓"
	if score.text != title: score.text = title
	next_button.text = "Next map" if compact else "Next: Quiet Junction"
	next_button.visible = visit_saved

func open_traffic() -> void :
	if visit_saved and ledger.can_enter("traffic", 1):
		get_tree().change_scene_to_file("res://quiet_junction.tscn")
