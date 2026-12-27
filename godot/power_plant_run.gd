extends "res://environment_lab.gd"
# Power Plant: the first playable OINKOYNK level.
# Builds on the Environment Lab course and adds a start card, a step-by-step
# objective naming the pig to use, a sealed exit yard, a timer, number-key
# character switching, restart, and a level-complete screen.

const LEVEL_TITLE := "POWER PLANT"
const KEY_HINTS := "Arrows move | Shift sprint | J jump | Space action | 1-8 switch pig | R restart"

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
	reset_movement_input()

func restart_level():
	get_tree().reload_current_scene()

func _process(delta):
	if not level_started or level_finished:
		# Keep the scene drawn but frozen behind the start or finish card.
		if is_instance_valid(hero) and is_instance_valid(camera):
			camera.position = hero.position + Vector3(0,4,7)
			camera.look_at(hero.position+Vector3(0,0.8,0))
		return
	super._process(delta)
	level_time += delta
	objective_label.text = "%s   %s\nENERGY %d" % [format_time(level_time), current_objective(), energy_tokens]
	if plant_complete:
		finish_level()

func _physics_process(delta):
	if not level_started or level_finished: return
	super._physics_process(delta)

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
	if event.keycode >= KEY_1 and event.keycode <= KEY_8:
		select_hero(event.keycode - KEY_1)
		return
	super._unhandled_key_input(event)
