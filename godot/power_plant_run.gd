extends "res://environment_lab.gd"
# Power Plant: the first playable OINKOYNK level.
# Builds on the Environment Lab course and adds a start card, a step-by-step
# objective naming the pig to use, a sealed exit yard, a timer, number-key
# character switching, restart, and a level-complete screen.

const LEVEL_TITLE := "POWER PLANT"
const KEY_HINTS := "Arrows move | Shift sprint | J jump | Space action | 1-8 switch pig | R restart"

const BALL_HOME := Vector3(0, 0.5, 2)
const BUFFER := 0.11
const GRACE := 0.09
var jump_queue := 0.0
var ledge_grace := 0.0
var camera_target := Vector3.ZERO
var camera_ready := false
var notice := ""
var notice_left := 0.0
var level_time := 0.0
var level_started := false
var level_finished := false
var objective_label: Label
var start_card: PanelContainer
var finish_card: PanelContainer
var finish_text: Label

func _ready():
	super._ready()
	# Seal the exit yard so the only way to the exit is through the gate.
	wall(Vector3(-11,1,9),Vector3(14,2,0.5))
	wall(Vector3(11,1,9),Vector3(14,2,0.5))
	var exit_sign = Label3D.new()
	exit_sign.text = "EXIT"
	exit_sign.font_size = 96
	exit_sign.pixel_size = 0.01
	exit_sign.position = Vector3(0,4.7,9)
	add_child(exit_sign)
	build_level_ui()
	# Stop both the simulation and the inherited touch controls behind the cards.
	practice_ball.freeze = true
	status.get_parent().hide()
	for b in sprint_button.get_parent().get_children():
		if b is Button and b.pressed.is_connected(request_jump):
			b.pressed.disconnect(request_jump)
			b.button_down.connect(request_jump)
	frame_player(0.0, true)
	# Buttons keep keyboard focus after a click, which swallows Space and Enter.
	for b in find_children("*", "Button", true, false):
		b.focus_mode = Control.FOCUS_NONE

func build_level_ui():
	var ui = CanvasLayer.new()
	ui.layer = 5
	add_child(ui)
	objective_label = Label.new()
	objective_label.add_theme_font_size_override("font_size", 26)
	objective_label.add_theme_color_override("font_outline_color", Color.BLACK)
	objective_label.add_theme_constant_override("outline_size", 6)
	objective_label.anchor_left = 0.0
	objective_label.anchor_right = 1.0
	objective_label.anchor_top = 1.0
	objective_label.anchor_bottom = 1.0
	objective_label.offset_top = -96
	objective_label.offset_bottom = -16
	objective_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui.add_child(objective_label)
	start_card = make_card(ui, "%s\n\nThe power is out and the exit gate is locked.\n1. Glitch restores the generator.\n2. Kick the ball onto the plate.\n3. Ride the gold elevator up to the relay.\n4. Walk through the open gate.\n\n%s\n\nPress Enter to start" % [LEVEL_TITLE, KEY_HINTS])
	var start_button = Button.new()
	start_button.text = "Start"
	start_button.custom_minimum_size = Vector2(160,52)
	start_button.pressed.connect(begin_level)
	start_card.get_child(0).add_child(start_button)
	finish_card = make_card(ui, "")
	finish_text = finish_card.get_child(0).get_child(0)
	var again = Button.new()
	again.text = "Play again"
	again.custom_minimum_size = Vector2(160,52)
	again.pressed.connect(restart_level)
	finish_card.get_child(0).add_child(again)
	finish_card.hide()

func make_card(ui: CanvasLayer, text: String) -> PanelContainer:
	var card = PanelContainer.new()
	card.anchor_left = 0.5
	card.anchor_right = 0.5
	card.anchor_top = 0.5
	card.anchor_bottom = 0.5
	card.offset_left = -330
	card.offset_right = 330
	card.offset_top = -230
	card.offset_bottom = 230
	var box = VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(box)
	var label = Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(600,0)
	label.add_theme_font_size_override("font_size", 22)
	box.add_child(label)
	ui.add_child(card)
	return card

func begin_level():
	if level_started: return
	level_started = true
	start_card.hide()
	status.get_parent().show()
	practice_ball.freeze = false
	practice_ball.sleeping = false
	reset_movement_input()

func restart_level():
	get_tree().call_deferred("reload_current_scene")

func _process(delta):
	if not level_started or level_finished:
		return
	var was_grounded := grounded
	var prior_damage := damage_count
	var prior_latch := circuit_latched
	jump_queue = maxf(0.0, jump_queue - delta)
	ledge_grace = maxf(0.0, ledge_grace - delta)
	notice_left = maxf(0.0, notice_left - delta)
	super._process(delta)
	if grounded:
		ledge_grace = 0.0
		if jump_queue > 0.0:
			request_jump()
	elif was_grounded and jump_speed < 0.0:
		ledge_grace = GRACE
	if prior_damage != damage_count:
		tell("Back at checkpoint")
	if circuit_latched and not prior_latch and respawn == Vector3.ZERO:
		respawn = Vector3(0, 0, 0.8)
		tell("Plate locked  •  Checkpoint saved")
	if practice_ball.position.y < -1.5 or absf(practice_ball.position.x) > 18.0 or absf(practice_ball.position.z) > 18.0:
		reset_ball()
	frame_player(delta, prior_damage != damage_count)
	level_time += delta
	objective_label.text = "%s   %s\nENERGY %d" % [format_time(level_time), current_objective(), energy_tokens]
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
	jump_queue = 0.0
	ledge_grace = 0.0

func request_jump():
	if not level_started or level_finished: return
	if grounded or ledge_grace > 0.0:
		grounded = true
		ledge_grace = 0.0
		jump_queue = 0.0
		super.request_jump()
	elif jump_speed <= 0.0:
		jump_queue = BUFFER

func play_action():
	if not level_started or level_finished: return
	# Keep the lab's power toggle, but make the course generator a one-time repair.
	if selected == 2 and powered and hero.position.distance_to(terminal.position) < 2.0:
		tell("Generator online")
		return
	super.play_action()

func frame_player(delta: float, snap: bool):
	var target := hero.position
	target.y = maxf(0.0, hero.position.y - 0.8) * 0.8
	var input_dir := (Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down") + touch_dir).limit_length()
	target += Vector3(input_dir.x, 0, input_dir.y) * 0.85
	if not camera_ready or snap:
		camera_target = target
		camera_ready = true
	else:
		camera_target = camera_target.lerp(target, 1.0 - exp(-9.0 * delta))
	camera.fov = 61.0
	camera.position = camera_target + Vector3(0, 6.7, 7.6)
	camera.look_at(camera_target + Vector3(0, 0.52, 0))
	# The lifted door otherwise passes between the camera and the pig.
	for part in puzzle_gate.get_children():
		if part is MeshInstance3D:
			part.visible = not (gate_unlocked() and puzzle_gate.position.y > 2.65)
	exit_indicator.visible = not (gate_unlocked() and hero.position.z > 2.0)

func current_objective() -> String:
	if plant_complete:
		return "Complete!"
	if not powered:
		if energy_tokens < 5:
			return "Grab a gold energy orb, then Glitch (3) powers the red generator"
		return "Switch to Glitch (3), walk to the red generator and press Space"
	if not circuit_latched:
		if selected in [0,1,3,4,5]:
			return "Push the ball onto the grey plate (Space near the ball)"
		return "Switch to Oynk (1) and kick the ball onto the grey plate"
	if not upper_relay:
		return "Jump (J) onto the gold elevator and ride it up to the relay"
	return "The gate is open: walk through the EXIT"

func finish_level():
	level_finished = true
	status.get_parent().hide()
	practice_ball.freeze = true
	reset_movement_input()
	finish_text.text = "%s COMPLETE\n\nTime %s\nEnergy left %d\nHazard hits %d\n\nPress Enter to play again" % [LEVEL_TITLE, format_time(level_time), energy_tokens, damage_count]
	finish_card.show()
	objective_label.text = ""

func format_time(t: float) -> String:
	return "%d:%05.2f" % [int(t) / 60, fmod(t, 60.0)]

func _unhandled_key_input(event):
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
