extends "res://environment_lab.gd"
# Power Plant: the first playable OINKOYNK level.
# Builds on the Environment Lab course and adds a start card, a step-by-step
# objective naming the pig to use, a sealed exit yard, a timer, number-key
# character switching, restart, and a level-complete screen.

const BALL_HOME := Vector3(0, 0.5, 2)
const BUFFER := 0.11
const GRACE := 0.09
const WARNING_TIME := 0.78
const Tour = preload("res://three/tour.gd")
var warning_played := false
var hud := preload("res://power_plant_hud.gd").new()
var cues := preload("res://sound/level_sound.gd").new()
var jump_queue := 0.0
var ledge_grace := 0.0
var camera_target := Vector3.ZERO
var camera_ready := false
var notice := ""
var notice_left := 0.0
var yard := preload("res://power_plant_yard.gd").new()
var sparks := preload("res://game/show_fx.gd").new()
var strike := preload("res://game/kick_impact.gd").new()
var secret_found := false
var recovery_left := 0.0
var hurt_left := 0.0
var last_spot := Vector3.ZERO
var feel := preload("res://game/body_feel.gd").new()
var level_time := 0.0
var level_started := false
var level_finished := false
var objective_label: Label
var start_card: PanelContainer
var finish_card: PanelContainer
var finish_text: Label

func _ready():
	super._ready()
	get_window().title = "OINKOYNK  /  Power Plant  •  Level 1  •  R2"
	add_child(cues)
	# Seal the exit yard so the only way to the exit is through the gate.
	wall(Vector3(-11,1,9),Vector3(14,2,0.5))
	wall(Vector3(11,1,9),Vector3(14,2,0.5))
	var exit_sign = Label3D.new()
	exit_sign.text = "EXIT"
	exit_sign.name = "ExitSign"
	exit_sign.font_size = 40
	exit_sign.pixel_size = 0.01
	exit_sign.position = Vector3(0,0.035,10.7)
	exit_sign.rotation.x = -PI/2
	exit_sign.modulate = Color("65f3d2")
	add_child(exit_sign)
	add_child(yard)
	yard.build(self)
	yard.advance_patrol(0.0)
	yard.tick(0.0)
	add_child(sparks)
	add_child(strike)
	strike.setup(camera)
	add_child(hud)
	hud.build(self)
	# Stop both the simulation and the inherited touch controls behind the cards.
	practice_ball.freeze = true
	practice_ball.hide()
	for token in energy_pickups: token.hide()
	status.get_parent().hide()
	for b in sprint_button.get_parent().get_children():
		if b is Button and b.pressed.is_connected(request_jump):
			b.pressed.disconnect(request_jump)
			b.button_down.connect(request_jump)
	camera.fov = 48
	camera.position = Vector3(-1.45,1.38,3.5)
	camera.look_at(Vector3(-1.05,0.83,0))
	# Buttons keep keyboard focus after a click, which swallows Space and Enter.
	for b in find_children("*", "Button", true, false):
		b.focus_mode = Control.FOCUS_NONE
		if b.button_down.is_connected(request_jump):
			b.button_down.connect(func(): jump_held = level_started and not level_finished)
			b.button_up.connect(func(): jump_held = false)
	warm_up()

func select_hero(i: int):
	super.select_hero(i)
	if hurt_left > 0.0: hero.hide()

func begin_level():
	if level_started: return
	level_started = true
	start_card.hide()
	hud.dashboard.show()
	frame_player(0.0, true)
	status.get_parent().show()
	practice_ball.show()
	for token in energy_pickups: token.show()
	practice_ball.freeze = false
	practice_ball.sleeping = false
	reset_movement_input()

func restart_level():
	get_tree().call_deferred("reload_current_scene")

# Behind the finish card the pig lands and the sparks fade. The clock and the
# controls stay stopped.
func settle(delta):
	sparks.tick(delta)
	jump_speed -= 18.0*delta
	hero.position.y = maxf(0.0, hero.position.y+jump_speed*delta)
	if hero.position.y == 0.0: jump_speed = 0.0
	walker.position = hero.position
	grounded = hero.position.y == 0.0
	pose_after_move(delta, Vector3.ZERO, grounded, jump_speed)
	feel.update(hero, delta, 0.0, 0.0, grounded)

# A hit hides the pig where it happened for a moment, then it is back.
func travel(delta: float):
	if hurt_left > 0.0:
		move_velocity = Vector3.ZERO
		turn_rate = 0.0
		return
	super.travel(delta)

func recover(delta):
	if hurt_left <= 0.0: return
	hurt_left = maxf(0.0, hurt_left-delta)
	if hurt_left > 0.0: return
	hero.show()
	feel.reset(hero)
	park_input()
	frame_player(delta, true)
	sparks.fire(hero.position, 15, 1.9, true)

func move_around(base: Vector3, radius: float, height: float):
	var push := clear_of(hero.position, base, radius, height, move_velocity)
	if push == Vector3.ZERO: return
	walker.position = hero.position
	walker.move_and_collide(push)
	hero.position = walker.position

func meet_ball():
	var push := clear_of(hero.position, practice_ball.position-Vector3.UP*0.4, 0.66, 0.8, move_velocity)
	if push == Vector3.ZERO: return
	# A ball rolling at the pig bounces off. A resting one is walked around.
	var away := -push.normalized()
	if practice_ball.linear_velocity.dot(away) < -1.2:
		practice_ball.linear_velocity -= away*practice_ball.linear_velocity.dot(away)*1.35
	else: move_around(practice_ball.position-Vector3.UP*0.4, 0.66, 0.8)

func _process(delta):
	if level_finished: settle(delta)
	if not level_started or level_finished:
		return
	recover(delta)
	last_spot = hero.position
	var view := camera.transform
	var was_grounded := grounded
	var prior_damage := damage_count
	var prior_latch := circuit_latched
	var prior_relay := upper_relay
	var prior_tokens := energy_tokens
	var prior_checkpoint := respawn
	recovery_left = maxf(0, recovery_left - delta)
	yard.advance_patrol(level_time)
	jump_queue = maxf(0.0, jump_queue - delta)
	ledge_grace = maxf(0.0, ledge_grace - delta)
	notice_left = maxf(0.0, notice_left - delta)
	var prior_landings := landing_count
	super._process(delta)
	if prior_damage == damage_count:
		meet_ball()
		move_around(terminal.position-Vector3.UP*0.6, 0.8, 1.3)
	if landing_count != prior_landings: feel.land(landing_strength * 8.0)
	if prior_damage != damage_count: feel.reset(hero)
	feel.update(hero, delta, Vector2(move_velocity.x, move_velocity.z).length(), turn_rate, grounded)
	if grounded:
		ledge_grace = 0.0
		if jump_queue > 0.0:
			request_jump()
	elif was_grounded and jump_speed < 0.0:
		ledge_grace = GRACE
	if prior_damage != damage_count:
		recovery_left = 1.3
		hurt_left = 0.38
		hero.hide()
		cues.cue("hit")
		tell("Back at checkpoint" if respawn != Vector3.ZERO else "Back at the start")
		sparks.fire(last_spot, 16, 2.0, true)
	elif prior_checkpoint != respawn:
		cues.cue("checkpoint")
		tell("Checkpoint saved")
	if not secret_found and hero.position.distance_to(yard.secret.position) < 1.05:
		secret_found = true
		cues.cue("bonus")
		energy_tokens += 10
		refresh_energy()
		tell("Hidden fuse  •  +10 energy")
		sparks.fire(hero.position, 28, 3.0, true)
	elif energy_tokens > prior_tokens:
		cues.cue("pickup")
		sparks.fire(hero.position, 6, 1.65)
	if not prior_relay and upper_relay:
		cues.cue("relay")
		tell("Relay online  •  Exit unlocked")
		sparks.fire(relay.position, 22, 2.1)
	if circuit_latched and not prior_latch:
		cues.cue("plate")
		sparks.fire(pressure_pad.position, 16, 2.0, true)
		# Advance the recovery point even after a detour to the east fuse.
		respawn = Vector3(0, 0, 0.8)
		tell("Plate locked  •  Checkpoint saved")
	if practice_ball.position.y < -1.5 or absf(practice_ball.position.x) > 18.0 or absf(practice_ball.position.z) > 18.0:
		reset_ball()
	# The hazard clock stops with the level. Sound once per charge, even on re-entry.
	if hazard_seconds_left() > WARNING_TIME or hazard_active():
		warning_played = false
	elif not warning_played and near_grid():
		cues.cue("warning")
		warning_played = true
	yard.tick(level_time)
	# The view stays on the hit, then cuts to the checkpoint with the pig.
	if hurt_left <= 0.0: frame_player(delta, false)
	else: camera.transform = view
	sparks.tick(delta)
	strike.tick(delta, false)
	level_time += delta
	hud.update_display()
	if plant_complete:
		finish_level()

func _physics_process(delta):
	if not level_started or level_finished: return
	super._physics_process(delta)

func tell(message: String):
	notice = message
	notice_left = 1.65

func reset_ball():
	if not level_started or level_finished: return
	# Recover to a fixed, playable line instead of spawning behind a wall or off the roof.
	super.reset_ball()
	practice_ball.position = BALL_HOME
	tell("Ball returned to the centre lane")

func reset_movement_input():
	super.reset_movement_input()
	if is_instance_valid(hud.pad): hud.pad.clear()
	jump_queue = 0.0
	ledge_grace = 0.0
	jump_held = false

func request_jump():
	if not level_started or level_finished or hurt_left > 0.0: return
	if grounded or ledge_grace > 0.0:
		grounded = true
		ledge_grace = 0.0
		jump_queue = 0.0
		super.request_jump()
		cues.cue("jump")
		feel.takeoff()
	elif jump_speed <= 0.0:
		jump_queue = BUFFER

func play_action():
	if not level_started or level_finished or hurt_left > 0.0: return
	# Keep the lab's power toggle, but make the course generator a one-time repair.
	if selected == 2 and powered and hero.position.distance_to(terminal.position) < 2.0:
		tell("Generator online")
		return
	var was_powered := powered
	var delta_ball := practice_ball.position - hero.position
	if selected in [0,1] and delta_ball.length() < 2.5 and delta_ball.slide(Vector3.UP).length() > 0.1:
		action_facing = delta_ball.slide(Vector3.UP)
	super.play_action()
	if powered and not was_powered:
		sparks.fire(terminal.position, 21, 2.5, true)
		cues.cue("power")
		tell("Power restored")
	elif selected in [0,1] and delta_ball.length() < 2.5:
		if DisplayServer.get_name() != "headless":
			strike.hit(practice_ball.position, delta_ball.normalized())
		sparks.fire(practice_ball.position, 12, 1.6)

func check_hazard():
	if recovery_left > 0.0:
		return
	var before := damage_count
	super.check_hazard()
	if damage_count != before: return
	# The optional fuse is guarded. A jump clears the drone, and its ring marks the hit area.
	var relative := hero.position - yard.drone.position
	if hero.position.y < 0.62 and Vector2(relative.x,relative.z).length() < 0.63:
		damage_count += 1
		hero.position = respawn
		walker.position = respawn
		jump_speed = 0.0
		grounded = true
		riding = false
		elevator_riding = false
		reset_movement_input()

func frame_player(delta: float, snap: bool):
	var target := hero.position
	target.y = maxf(0.0, hero.position.y - 0.8) * 0.8
	target += (move_velocity*0.2).limit_length(1.05)
	if yard.aiming:
		target += (pressure_pad.position-hero.position).slide(Vector3.UP).limit_length(1.55)
	if not camera_ready or snap:
		camera_target = target
		camera_ready = true
	else:
		camera_target = camera_target.lerp(target, 1.0 - exp(-9.0 * delta))
	var pace := clampf((Vector2(move_velocity.x,move_velocity.z).length()-WALK_SPEED)/(SPRINT_SPEED-WALK_SPEED),0.0,1.0)
	camera.fov = 61.0 if snap or not level_started else lerpf(camera.fov, 61.0+3.0*pace, 1.0-exp(-4.0*delta))
	camera.position = camera_target + Vector3(0, 6.7, 7.6)
	camera.look_at(camera_target + Vector3(0, 0.52, 0))
	# The lifted door otherwise passes between the camera and the pig.
	for part in puzzle_gate.get_children():
		if part is MeshInstance3D:
			part.visible = not (gate_unlocked() and puzzle_gate.position.y > 2.65)
	exit_indicator.visible = camera.position.z < 7.5
	$ExitSign.visible = gate_unlocked()

func near_grid() -> bool:
	var d := hero.position - hazard.position
	return absf(d.x) < 2.5 and absf(d.z) < 2.65

func yard_hint() -> String:
	if not near_grid(): return ""
	if hero.position.z < hazard.position.z + 1.1 and absf(hero.position.x - hazard.position.x) < 1.8:
		if hazard_active(): return "Live floor! Go around the red grid."
		if hazard_seconds_left() <= WARNING_TIME: return "Floor charging. Step off the stripes!"
	if not secret_found: return "Jump past the drone for the purple fuse."
	return ""

func current_objective() -> String:
	if plant_complete: return "Complete!"
	if not powered:
		if energy_tokens < 5: return "Grab a gold orb to recharge the generator."
		if selected != 2: return "Switch to Glitch (3) to restore power."
		if hero.position.distance_to(terminal.position) < 2.0: return "Press Space to link the generator."
		return "Follow the mint marker to the red generator."
	if not circuit_latched:
		if selected not in [0,1]: return "Switch to Oynk (1) to kick the ball."
		if hero.position.distance_to(practice_ball.position) >= 2.5: return "Move behind the ball. Use B to return it."
		if not yard.aligned:
			return "Line up behind the ball. Aim for a mint guide."
		return "Press Space to send the ball onto the plate."
	if not upper_relay:
		if elevator_riding: return "Stay aboard until the relay lights up."
		if lift_waiting: return "Step out from under the lift."
		return "Jump (J) onto the gold lift when it comes down."
	return "Go through the gate between the green lights."

func finish_level():
	level_finished = true
	cues.cue("clear")
	strike.reset()
	status.get_parent().hide()
	practice_ball.freeze = true
	reset_movement_input()
	hud.dashboard.hide()
	finish_text.text = "RUN COMPLETE   /   %s\n%d energy     %s\nHidden fuse   %s" % [format_time(level_time), energy_tokens, Tour.hits(damage_count), "1 / 1" if secret_found else "0 / 1"]
	finish_card.show()
	objective_label.text = ""

func format_time(t: float) -> String:
	var ticks := roundi(t * 100)
	return "%d:%02d.%02d" % [ticks / 6000, (ticks / 100) % 60, ticks % 100]

func _unhandled_key_input(event):
	if event is InputEventKey and event.keycode == KEY_J and not event.echo:
		jump_held = event.pressed and level_started and not level_finished
	if not (event is InputEventKey and event.pressed and not event.echo): return
	if event.keycode == KEY_R:
		restart_level()
		return
	if not level_started:
		if event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			begin_level()
		return
	if level_finished:
		if event.keycode in [KEY_ENTER, KEY_KP_ENTER]:
			restart_level()
		return
	if event.keycode == KEY_B:
		reset_ball()
		return
	if event.keycode >= KEY_1 and event.keycode <= KEY_8:
		select_hero(event.keycode - KEY_1)
		return
	super._unhandled_key_input(event)
