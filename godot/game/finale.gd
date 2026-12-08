extends "res://game/coffee.gd"

const Cast = preload("res://game/finale_cast.gd")
const PennyActor = preload("res://game/penny_actor.gd")
var penny_visual: Node3D
const Motion = preload("res://game/snort_motion.gd")
const Show = preload("res://game/show_fx.gd")
const HOME: = Vector3(0, 13.7, 18)
const LOOK: = Vector3(0, 0.52, - 0.35)
const CENTERS: Array[Vector3] = [
	Vector3(-5.79, 0, -2.59), Vector3(-1.91, 0, -2.59), Vector3(1.94, 0, -2.59), Vector3(5.73, 0, -2.59), 
	Vector3(-5.79, 0, 2.63), Vector3(-1.91, 0, 2.63), Vector3(1.94, 0, 2.63), Vector3(5.73, 0, 2.63)]
const CREW: = ["Oynk", "Penny", "Porkchop", "Glitch", "Snort", "Truffle", "Nibbles", "Grumble"]
const ACTIONS: = ["Kick", "Kick", "Smash", "Link", "Shockwave", "Pull", "Burrow", "Rewind"]
const POWER: Array[Color] = [Color("#fbc575"), Color("#76d6c6"), Color("#f19973"), Color("#7dc8ff"), Color("#e791c5"), Color("#eca95c"), Color("#a4d082"), Color("#c3a1f4")]
const RAIL: = Color("#624553")
const MIDNIGHT: = Color("#24253c")
const MINT: = Color("#8ee4c9")
const FINISH: = Vector3(4.48, 0.72, - 0.06)
const CATCH_AT: = 0.43
const CATCH_WIDTH: = 0.14
const CHECKPOINT: = 7

var station: = 0
var flash: = 0.0
var actor: Motion
var fx: = Show.new()
var arm_lamps: Array[MeshInstance3D] = []
var plates: Array[MeshInstance3D] = []
var bus: Array[MeshInstance3D] = []
var curtain: Node3D
var props: Array[Node3D] = []
var token: RigidBody3D
var token_age: = 0.0
var already_routed: = false
var junction: = false
var links: = 0
var ore_target: = Vector3.ZERO
var subway: = false
var tunnel_target: = 0.0
var gear_phase: = 1.0
var rewind: = false
var charges: = 3
var engine_running: = false
var engine_ball: RigidBody3D
var finish_dominoes: Array[RigidBody3D] = []
var final_drops: = 0
var secondary: Button
var recover_btn: Button
var header_cache: = ""
var show_coin: MeshInstance3D
var fixed_view: = false

func setup_input() -> void :
	super.setup_input()
	for name_in in ["team_primary", "team_secondary", "team_checkpoint"]:
		if not InputMap.has_action(name_in):
			InputMap.add_action(name_in)
			var map: = InputEventKey.new()
			map.physical_keycode = KEY_Q if name_in == "team_primary" else (KEY_E if name_in == "team_secondary" else KEY_C)
			InputMap.action_add_event(name_in, map)

func make_room() -> void :
	make_lighting()
	camera.position = HOME
	camera.look_at(LOOK)
	var env: = get_children().filter( func(n): return n is WorldEnvironment)[0] as WorldEnvironment
	env.environment.background_color = Color("#171926")
	env.environment.ambient_light_color = Color("#cad1ec")
	env.environment.ambient_light_energy = 0.54
	static_box(Vector3(0, - 0.31, 0), Vector3(16, 0.6, 9), MIDNIGHT)
	Art.box(self, Vector3(0, - 0.51, 0), Vector3(17.9, 0.22, 10.1), RAIL)
	for side in [-1, 1]:
		static_box(Vector3(0, 0.13, side * 4.47), Vector3(16, 0.29, 0.17), RAIL)
		static_box(Vector3(side * 7.95, 0.13, 0), Vector3(0.18, 0.29, 9), RAIL)
	for i in range(8):
		var b: = CENTERS[i]
		Art.box(self, b + Vector3(0, 0.036, 0), Vector3(3.66, 0.078, 2.58), MIDNIGHT.lightened(0.075))
		var side: = -1.0 if i < 4 else 1.0
		plates.append(Art.box(self, b + Vector3(0, 0.105, side * 0.93), Vector3(3.56, 0.055, 0.11), POWER[i].darkened(0.53)))
		bus.append(Art.box(self, Vector3(b.x, 0.099, side * 0.58), Vector3(0.083, 0.032, 0.79), POWER[i].darkened(0.6)))
		arm_lamps.append(Art.oval(self, b + Vector3(-1.49, 0.32, side * 1.06), Vector3(0.115, 0.129, 0.104), POWER[i], 0.28))
		make_label(self, "%d  %s" % [i + 1, CREW[i].to_upper()], b + Vector3(0.05, 0.29, side * 1.07), POWER[i].lightened(0.13), 0.0057)
		var pod: = Node3D.new()
		add_child(pod)
		pod.position = b
		props.append(pod)
	Art.box(self, Vector3(0, 0.055, 0), Vector3(15.0, 0.08, 1.02), RAIL)
	for j in range(17):
		Art.box(self, Vector3(-6.9 + j * 0.85, 0.102, 0), Vector3(0.15, 0.021, 0.69), Color("#96705e"))
	Art.box(self, Vector3(0, 1.15, -4.69), Vector3(15.96, 2.2, 0.31), MIDNIGHT)
	for j in range(9):
		var x: = -6.85 + j * 1.71
		var col: = POWER[j % 8].darkened(0.21)
		Art.box(self, Vector3(x, 1.29, -4.51), Vector3(1.26, 1.56, 0.095), RAIL.lightened(0.13), 0.32)
		Art.box(self, Vector3(x, 1.38, -4.45), Vector3(0.71, 0.85, 0.048), col, 0.29)
		Art.oval(self, Vector3(x, 2.09, -4.44), Vector3(0.124, 0.137, 0.094), GOLD, 0.31, 0.53)
	make_label(self, "THE DOMINO ENGINE", Vector3(0, 2.59, -4.41), GOLD, 0.0082)
	Art.cylinder(self, FINISH - Vector3.UP * 0.58, 0.59, 0.237, MIDNIGHT)
	core = Art.oval(self, FINISH, Vector3(0.54, 0.77, 0.54), GOLD, 0.36, 0.98)
	show_coin = Art.oval(self, Vector3.ZERO, Vector3(0.22, 0.14, 0.24), MINT, 0.36, 0.57)
	curtain = Node3D.new()
	add_child(curtain)
	make_player()
	add_child(fx)

func make_label(parent: Node3D, value: String, at: Vector3, color: Color, px: float) -> void :
	var title: = Label3D.new()
	title.text = value
	title.font_size = 56
	title.outline_size = 8
	title.pixel_size = px
	title.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	title.modulate = color
	parent.add_child(title)
	title.position = at

func decorate_player() -> void :
	pass

func make_audio() -> void :
	super.make_audio()
	for i in range(8):
		sounds.append(tone(190.0 + float(i) * 41, 0.18, 1.61))

func add_stage_actions() -> void :
	secondary = Button.new()
	secondary.focus_mode = Control.FOCUS_NONE
	secondary.custom_minimum_size = Vector2(122, 54)
	secondary.pressed.connect(alternate)
	actions.add_child(secondary)
	actions.move_child(secondary, 1)
	recover_btn = Button.new()
	recover_btn.text = "Restore  [C]"
	recover_btn.focus_mode = Control.FOCUS_NONE
	recover_btn.custom_minimum_size.y = 54
	recover_btn.pressed.connect(restore_checkpoint)
	actions.add_child(recover_btn)
	actions.move_child(recover_btn, 3)
	var back: = Button.new()
	back.text = "Clockwork"
	back.focus_mode = Control.FOCUS_NONE
	back.pressed.connect( func(): get_tree().change_scene_to_file("res://clockwork.tscn"))
	actions.add_child(back)
	actions.move_child(back, 4)
	var motion: = Button.new()
	motion.text = "Motion: on"
	motion.focus_mode = Control.FOCUS_NONE
	motion.pressed.connect( func():
		fixed_view = not fixed_view
		motion.text = "Motion: off" if fixed_view else "Motion: on")
	actions.add_child(motion)
	actions.move_child(motion, 5)

func near(at: Vector3, range_limit: float) -> bool:
	return Vector2(player.position.x, player.position.z).distance_to(Vector2(at.x, at.z)) <= range_limit

func at(local_x: float, local_z: float) -> Vector3:
	return CENTERS[mini(station, 7)] + Vector3(local_x, 0, local_z)

func delete_owned(n: Node) -> void :
	if is_instance_valid(n):
		n.get_parent().remove_child(n)
		n.queue_free()

func clear_scene_props() -> void :
	for cast_member in curtain.get_children():
		delete_owned(cast_member)
	for pod in props:
		for item in pod.get_children():
			delete_owned(item)
	for d in finish_dominoes:
		delete_owned(d)
	finish_dominoes.clear()
	delete_owned(engine_ball)
	engine_ball = null
	delete_owned(token)
	token = null

func restart() -> void :
	clear_scene_props()
	engine_running = false
	unlocked = false
	complete = false
	final_drops = 0
	flash = 0.0
	charges = 3
	core.hide()
	fx.reset()
	var rec: = saved_engine_checkpoint()
	set_station(CHECKPOINT if rec else 0)
	if rec:
		status.text = "Checkpoint: seven pigs ready. Grumble can finish the engine."

func saved_engine_checkpoint() -> bool:
	return progress.finale_checkpoint == CHECKPOINT and not progress.finale_cleared

func save_engine_checkpoint() -> Error:
	return progress.mark_finale_checkpoint() if not "--test" in OS.get_cmdline_user_args() else OK

func save_engine_completion() -> Error:
	return progress.record_finale() if not "--test" in OS.get_cmdline_user_args() else OK

func clear_engine_on_retry() -> void :
	if not "--test" in OS.get_cmdline_user_args() and progress.finale_checkpoint != 0:
		progress.clear_finale_checkpoint()

func install_station_visual(index: int) -> void :
	penny_visual = null
	pig.position.y = 0.0
	if index == 1:
		for old_visual in pig.get_children():
			delete_owned(old_visual)
		hooves.clear()
		pig.scale = Vector3.ONE
		actor = null
		penny_visual = PennyActor.new()
		pig.add_child(penny_visual)
		penny_visual.position.y = 0.075 - 0.6
	else:
		actor = Motion.new(Cast.build(pig, hooves, index))
		actor.reset()

func set_station(index: int) -> void :
	station = index
	delete_owned(token)
	token = null
	var b: = CENTERS[index]
	pig.show()
	show_coin.hide()
	install_station_visual(index)
	has_goal = false
	player.velocity = Vector3.ZERO
	player.position = b + Vector3(-1.31 if index != 3 and index != 7 else - 0.28, 0.6, 0.48 if index != 7 else 0.76)
	pig.rotation.y = PI / 2
	subway = false
	junction = false
	links = 0
	token_age = 0.0
	already_routed = false
	gear_phase = 1.0
	rewind = false
	var pod: = props[index]
	for old in pod.get_children():
		delete_owned(old)
	var cue: = ""
	match index:
		0:
			token = make_token(at(0, 0), POWER[index])
			cue = "Oynk: kick the ball into the gold receiver."
			socket(pod, 1.17, 0, POWER[index])
		1:
			token = make_token(at(0, 0), POWER[index])
			cue = "Penny: redirect the junction [E], then kick cargo down the branch."
			Art.box(pod, Vector3(0.18, 0.075, 0.53), Vector3(0.46, 0.085, 0.33), RAIL)
			make_label(pod, "SWITCH", Vector3(0.18, 0.2, 0.62), POWER[index], 0.0045)
			socket(pod, 1.24, - 0.58, POWER[index])
		2:
			token = make_token(at( - 0.69, 0), POWER[index])
			cue = "Porkchop: smash the crate to release the piston."
			Art.box(pod, Vector3(0.03, 0.4, 0), Vector3(0.61, 0.72, 0.53), Color("#af785f")).name = "Crate"
			socket(pod, 1.15, 0, POWER[index])
		3:
			for i in [-1, 1]:
				var tip: = Art.cylinder(pod, Vector3(0.68 * i, 0.31, - 0.07), 0.18, 0.63, RAIL)
				tip.name = "Left" if i < 0 else "Right"
				make_label(pod, "I" if i < 0 else "II", Vector3(0.68 * i, 0.7, - 0.07), POWER[index], 0.0056)
			cue = "Glitch: link console I, then console II."
		4:
			token = make_token(at(0, 0), POWER[index], true)
			cue = "Snort: get behind the drum and pulse it onto the pad."
			socket(pod, 1.2, 0, POWER[index])
		5:
			token = make_token(at( - 0.61, 0), POWER[index])
			cue = "Truffle: stand on the far side of the cradle and pull the iron across."
			socket(pod, 0.9, 0, POWER[index])
		6:
			Art.box(pod, Vector3(0, 0.13, 0), Vector3(2.24, 0.078, 0.34), Color("#4a8877"))
			Art.box(pod, Vector3(0, 0.39, 0), Vector3(0.21, 0.59, 0.69), RAIL)
			socket(pod, -1.07, 0, POWER[index])
			socket(pod, 1.06, 0, POWER[index])
			cue = "Nibbles: burrow at the near mouth, move through, then surface at the far mouth."
		7:
			Art.box(pod, Vector3(0, 0.13, 0), Vector3(2.96, 0.075, 0.4), RAIL)
			socket(pod, - 0.12, 0, POWER[index])
			Art.oval(pod, Vector3(1.18, 0.36, 0), Vector3(0.25, 0.25, 0.22), POWER[index], 0.52).name = "TimeGear"
			cue = "Grumble: rewind the gear [Q], then catch in the lit zone [E]."
	status.text = cue
	update_hud()

func socket(pod: Node3D, x: float, z: float, tint: Color) -> void :
	Art.cylinder(pod, Vector3(x, 0.114, z), 0.35, 0.08, tint)
	Art.cylinder(pod, Vector3(x, 0.16, z), 0.24, 0.04, MIDNIGHT)

func make_token(origin: Vector3, tint: Color, drum: = false) -> RigidBody3D:
	var d: = RigidBody3D.new()
	d.collision_layer = 4
	d.collision_mask = 1
	d.axis_lock_linear_y = true
	d.gravity_scale = 0.0
	d.linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	d.linear_damp = 0.55
	d.continuous_cd = true
	add_child(d)
	d.position = origin + Vector3.UP * 0.33
	d.freeze = true
	var hit: = SphereShape3D.new()
	hit.radius = 0.25
	collider(d, hit)
	if drum:
		Art.cylinder(d, Vector3.ZERO, 0.24, 0.47, tint.darkened(0.22))
		for y in [ - 0.22, 0.2]:
			Art.cylinder(d, Vector3.UP * y, 0.255, 0.055, tint)
	else:
		Art.oval(d, Vector3.ZERO, Vector3(0.25, 0.25, 0.25), tint, 0.35, 0.18)
	return d

func act_station(cue: StringName, heading: Vector3 = Vector3.ZERO) -> void :
	match cue:
		&"Kick", &"Smash", &"Pulse", &"Pull", &"Repel":
			if is_instance_valid(penny_visual):
				pig.rotation.y = atan2(heading.x, heading.z)
				penny_visual.action(&"Kick", 0.47, 0.175)
			else: actor.play("pulse")
		&"Redirect": penny_visual.action(&"Redirect", 0.72)
		&"Rewind": actor.play("pulse")
		&"Celebrate": actor.play("clear")

func fire_token(vector: Vector3, cue: StringName = &"Kick") -> void :
	token.freeze = false
	token.linear_velocity = vector
	token_age = 0.01
	act_station(cue, vector)
	play_sound(3 + station)

func kick() -> void :
	if station >= 8 or complete:
		return
	if token_age > 0.0:
		return
	match station:
		0, 1, 4:
			var gap: = token.position - player.position
			gap.y = 0
			var reach: = 1.47 if station == 4 else 1.18
			if gap.length() > 0.25 and gap.length() < reach:
				fire_token(gap.normalized() * (5.6 if station == 4 else 5.15), &"Pulse" if station == 4 else &"Kick")
				status.text = "Follow the moving drum." if station == 4 else "Watch the receiver."
			else:
				status.text = "Stand close and line up behind the object."
		2:
			if near(at(0.03, 0), 0.94):
				delete_owned(props[2].get_node_or_null("Crate"))
				fire_token(Vector3(5.35, 0, 0), &"Smash")
				status.text = "Crate smashed. The piston is rolling."
		3:
			var sign_x: = - 0.68 if links == 0 else 0.68
			if near(at(sign_x, - 0.07), 0.56):
				var c: = props[3].get_node("Left" if links == 0 else "Right") as MeshInstance3D
				set_lamp(c, true, POWER[3])
				links += 1
				act_station(&"Link", c.global_position - player.position)
				if links == 2:
					handoff()
					return
				status.text = "Console I is live. Link II next."
			else:
				status.text = "Stand by the next console: " + ("I." if links == 0 else "II.")
		5:
			if near(token.position, 2.42):
				var delta: = player.position - token.position
				delta.y = 0
				fire_token(delta.normalized() * 5.1, &"Pull")
				status.text = "Iron pulled toward Truffle."
		6:
			if subway:
				if near(at(1.06, 0), 0.18):
					act_station(&"Surface", Vector3.RIGHT)
					handoff()
				elif near(at(-1.07, 0), 0.18):
					subway = false
					pig.show()
					act_station(&"Surface", Vector3.LEFT)
					show_coin.hide()
					status.text = "Back at the near mouth. Try the far end."
				else:
					status.text = "Surface only at either tunnel mouth."
			elif near(at(-1.07, 0), 0.55):
				subway = true
				player.position = at(-1.07, 0) + Vector3.UP * 0.6
				has_goal = false
				tunnel_target = player.position.x
				pig.hide()
				show_coin.show()
				act_station(&"Dive", Vector3.RIGHT)
				status.text = "Tap the far mouth, or hold right. Surface there."
		7:
			if charges > 0 and not rewind and near(at(0, 0.65), 0.86):
				charges -= 1
				rewind = true
				act_station(&"Rewind", Vector3.FORWARD)
				play_sound(10)
				status.text = "Rewinding. Catch in the mint zone [E]."

func alternate() -> void :
	if station == 1 and near(at(0.18, 0.53), 0.67):
		junction = not junction
		act_station(&"Redirect")
		status.text = "Branch aligned. Kick toward the junction." if junction else "Junction reset to straight."
		play_sound(4)
	elif station == 5 and token_age <= 0.0 and near(token.position, 2.42):
		var delta: = token.position - player.position
		delta.y = 0
		fire_token(delta.normalized() * 4.95, &"Repel")
		status.text = "Iron repelled away from Truffle."
	elif station == 7 and rewind and near(at(0, 0.65), 0.86):
		if absf(gear_phase - CATCH_AT) <= CATCH_WIDTH:
			act_station(&"Catch", Vector3.FORWARD)
			handoff()
		else:
			status.text = "The gear isn’t in the mint zone yet."

func finale_burst(pos: Vector3, count: int, strength: float) -> void :
	fx.fire(pos, count, strength, true)

func handoff() -> void :
	if station >= 8:
		return
	finale_burst(CENTERS[station] + Vector3.UP * 0.11, 12, 1.34)
	play_sound(3 + station)
	flash = 0.3
	if station == 7:
		start_engine()
		return
	var next: = station + 1
	if next == CHECKPOINT and not "--test" in OS.get_cmdline_user_args():
		var saved: = save_engine_checkpoint()
		set_station(next)
		if saved == OK:
			status.text = "Checkpoint saved. Grumble: rewind, then catch."
		else:
			status.text = "Checkpoint could not be saved. You can still finish this run."
		return
	set_station(next)

func restore_checkpoint() -> void :
	if station != CHECKPOINT or charges > 0 or rewind:
		return
	charges = 3
	gear_phase = 1.0
	act_station(&"Restore")
	status.text = "Charges restored. All seven handoffs are still ready."
	play_sound(10)

func _unhandled_input(event: InputEvent) -> void :
	if not subway:
		super._unhandled_input(event)
		return
	var screen: = Vector2.ZERO
	if event is InputEventScreenTouch and event.pressed:
		screen = event.position
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		screen = event.position
	else:
		return
	var p: Variant = Plane(Vector3.UP, 0).intersects_ray(camera.project_ray_origin(screen), camera.project_ray_normal(screen))
	if p is Vector3:
		tunnel_target = clampf(p.x, at(-1.07, 0).x, at(1.06, 0).x)

func advance_tunnel(delta: float) -> void :
	var dx: = Input.get_axis("left", "right")
	var target: = tunnel_target if absf(dx) < 0.1 else player.position.x + dx * 0.3
	player.position.x = clampf(move_toward(player.position.x, target, 3.3 * delta), at(-1.07, 0).x, at(1.06, 0).x)
	if absf(dx) > 0.1:
		tunnel_target = player.position.x
	show_coin.position = Vector3(player.position.x, 0.25, player.position.z)

func advance_token(delta: float) -> void :
	if token_age <= 0.0:
		return
	token_age += delta
	if station == 1 and not already_routed and token.position.x > at(0.41, 0).x:
		already_routed = true
		token.linear_velocity = Vector3(4.1, 0, -2.64 if junction else 0.0)
	var target: = at(1.17, 0)
	match station:
		1: target = at(1.24, - 0.58)
		2: target = at(1.15, 0)
		4: target = at(1.2, 0)
		5: target = at(0.9, 0)
	if Vector2(token.position.x, token.position.z).distance_to(Vector2(target.x, target.z)) < 0.29:
		handoff()
	elif token_age > 1.16:
		token.freeze = true
		token.linear_velocity = Vector3.ZERO
		token.position = at( - 0.69 if station == 2 else ( - 0.61 if station == 5 else 0.0), 0) + Vector3.UP * 0.33
		token_age = 0.0
		already_routed = false
		status.text = "Missed the receiver. The object is back at the start."
		if station == 2:
			Art.box(props[2], Vector3(0.03, 0.4, 0), Vector3(0.61, 0.72, 0.53), Color("#af785f")).name = "Crate"

func start_engine() -> void :
	station = 8
	engine_running = true
	rewind = false
	status.text = "Eight handoffs complete. Watch the engine run."
	for j in range(7):
		var d: = RigidBody3D.new()
		d.mass = 0.32
		d.continuous_cd = true
		d.collision_layer = 4
		d.collision_mask = 5
		add_child(d)
		d.position = Vector3(-2.26 + j * 0.68, 0.55, - 0.04)
		var hull: = BoxShape3D.new()
		hull.size = Vector3(0.17, 1.07, 0.7)
		collider(d, hull)
		Art.box(d, Vector3.ZERO, hull.size, POWER[j], 0.27)
		finish_dominoes.append(d)
	engine_ball = make_token(Vector3(-4.22, 0, - 0.04), GOLD)
	engine_ball.collision_mask = 5
	engine_ball.freeze = false
	engine_ball.axis_lock_linear_y = false
	engine_ball.gravity_scale = 1.0
	engine_ball.linear_velocity = Vector3(6.6, 0, 0)
	player.position = Vector3(4.22, 0.6, 1.3)
	has_goal = false
	engine_started_pose()
	update_hud()

func engine_started_pose() -> void :
	act_station(&"Celebrate")

func curtain_call() -> void :
	for i in range(8):
		var cameo: = Node3D.new()
		curtain.add_child(cameo)
		var unused: Array[MeshInstance3D] = []
		if i == 1:
			cameo.add_child(PennyActor.new())
		else:
			Cast.build(cameo, unused, i)
		cameo.scale *= 0.79
		cameo.position = Vector3(-5.63 + i * 1.59, 0.196 if i == 1 else 0.6, -3.92)
		var tint: = POWER[i]
		Art.cylinder(curtain, Vector3(cameo.position.x, 0.106, cameo.position.z), 0.47, 0.17, tint.darkened(0.28))
	make_label(curtain, "OYNKOPOLIS RESTORED", Vector3(0, 2.2, -3.67), MINT, 0.0079)

func set_lamp(m: MeshInstance3D, live: bool, tint: Color) -> void :
	var paint: = m.material_override as StandardMaterial3D
	paint.emission = tint
	paint.emission_enabled = live
	paint.emission_energy_multiplier = 0.76

func update_hud() -> void :
	for i in range(8):
		set_lamp(arm_lamps[i], i <= station, POWER[i])
		set_lamp(plates[i], i < station, POWER[i])
		set_lamp(bus[i], i < station, POWER[i])
	var text: = "09  DOMINO ENGINE\n%s   /   %d/8 HANDOFFS" % [CREW[station].to_upper() if station < 8 else "THE CREW", station]
	if station == 7:
		text += "   /   %d CHARGES" % charges
	if complete:
		text += "   /   CAMPAIGN CLEARED"
	if text != header_cache:
		score.text = text
		header_cache = text
	var action: String = (ACTIONS[station] if not subway else "Surface") if station < 8 else "Complete"
	kick_button.text = action + "  [Q]" if station < 8 else action
	kick_button.disabled = station >= 8 or (station == 7 and (rewind or charges == 0))
	secondary.visible = station in [1, 5, 7]
	secondary.text = ("Redirect" if station == 1 else ("Repel" if station == 5 else "Catch")) + "  [E]"
	recover_btn.visible = station == 7
	recover_btn.disabled = charges > 0 or rewind

func step_station_visual(delta: float, distance: float) -> void :
	if is_instance_valid(penny_visual):
		pig.position.y = 0.0
		var at: = player.position
		var in_pod: = absf(at.x - CENTERS[1].x) < 1.83 and absf(at.z - CENTERS[1].z) < 1.29
		var floor_y: = 0.095 if absf(at.z) < 0.51 else (0.075 if in_pod else - 0.01)
		penny_visual.position.y = floor_y - at.y
		penny_visual.tick(delta, distance / maxf(delta, 0.001))
	else:
		actor.advance(delta, distance, fixed_view)

func _physics_process(delta: float) -> void :
	if reset_queued or Input.is_action_just_pressed("restart"):
		reset_queued = false
		clear_engine_on_retry()
		restart()
	var last: = player.position
	if subway:
		advance_tunnel(delta)
	else:
		advance_player(delta)
		step_station_visual(delta, last.distance_to(player.position))
	if Input.is_action_just_pressed("team_primary"):
		kick()
	if Input.is_action_just_pressed("team_secondary"):
		alternate()
	if Input.is_action_just_pressed("team_checkpoint"):
		restore_checkpoint()
	if station in [0, 1, 2, 4, 5]:
		advance_token(delta)
	if station == 7:
		if rewind:
			gear_phase = maxf(0.0, gear_phase - delta * 0.63)
			if gear_phase <= 0.0:
				rewind = false
				status.text = "Missed. Restore [C] preserves the seven handoffs." if charges == 0 else "Missed. Rewind and try the zone again."
		else:
			gear_phase = minf(1.0, gear_phase + delta * 2.6)
		var g: = props[7].get_node("TimeGear") as MeshInstance3D
		g.position.x = lerpf(-1.17, 1.18, gear_phase)
		set_lamp(g, rewind and absf(gear_phase - CATCH_AT) <= CATCH_WIDTH, POWER[7])
	if engine_running and not unlocked:
		final_drops = finish_dominoes.filter( func(d): return d.global_transform.basis.y.dot(Vector3.UP) < 0.69).size()
		if finish_dominoes.size() == 7 and final_drops == 7:
			unlocked = true
			core.show()
			status.text = "The engine is alive. Recover the final core."
			finale_burst(FINISH, 22, 1.9)
			play_sound(2)
	if unlocked and not complete:
		if not fixed_view:
			core.rotate_y(delta * 1.88)
		if player.position.distance_to(FINISH) < 0.57:
			complete = true
			core.hide()
			status.text = "DOMINO ENGINE RESTORED. Oynkopolis is back in motion."
			if save_engine_completion() != OK:
				status.text += " Progress could not be saved."
			act_station(&"Celebrate")
			curtain_call()
			finale_burst(FINISH, 32, 2.13)
			play_sound(2)
	fx.tick(delta)
	var dims: = get_viewport().get_visible_rect().size
	camera.size = maxf(11.95, 20.25 / maxf(0.45, dims.x / maxf(dims.y, 1.0)))
	update_hud()
