extends CanvasLayer
const INK := Color("0d172df5")
const FIELD := Color("152643f5")
const MINT := Color("65f3d2")
const CREAM := Color("fff4de")
const PINK := Color("ff86ac")
const MUTED := Color("b6c9e4")
const GOLD := Color("ffcb61")
const GROUPS := ["GENERATOR", "PRESSURE PLATE", "ELEVATOR", "EXIT"]
var level
var dashboard := Control.new()
var phase: Label
var task: Panel
var stats: Label
var toast: Label
var bearing: Label
var toggle := Button.new()
var stages: Array[ColorRect] = []
var selectors: Array[Button] = []
var control_row: HBoxContainer
var pad: Control
var plain := skin(FIELD, 10)
var accent := skin(MINT, 10)
var bold := FontVariation.new()

func skin(color: Color, radius: int, pad := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(pad)
	s.corner_detail = 8
	return s

func label(parent: Node, value: String, size: int, color: Color, heavy := false) -> Label:
	var item := Label.new()
	item.text = value
	item.add_theme_color_override("font_color", color)
	item.add_theme_font_size_override("font_size", size)
	if heavy: item.add_theme_font_override("font", bold)
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(item)
	return item

func button_style(b: Button, active := false):
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_stylebox_override("normal", accent if active else plain)
	b.add_theme_stylebox_override("hover", skin(CREAM, 10))
	b.add_theme_stylebox_override("pressed", skin(GOLD, 10))
	b.add_theme_color_override("font_color", INK if active else CREAM)
	b.add_theme_color_override("font_hover_color", INK)
	b.add_theme_color_override("font_pressed_color", INK)
	b.add_theme_color_override("font_hover_pressed_color", INK)
	b.add_theme_font_size_override("font_size", 16)
	b.add_theme_font_override("font", bold)

func info_card(finish: bool) -> PanelContainer:
	var card := PanelContainer.new()
	add_child(card)
	card.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	card.position = Vector2(62, get_viewport().get_visible_rect().size.y * 0.5 - (216 if finish else 245))
	card.custom_minimum_size = Vector2(471, 490 if not finish else 432)
	var frame := skin(INK, 25, 30)
	frame.border_width_top = 5
	frame.border_color = MINT if finish else PINK
	frame.shadow_color = Color("090b205e")
	frame.shadow_size = 13
	card.add_theme_stylebox_override("panel", frame)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 12)
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(stack)
	label(stack, "OINKOYNK    /    OYNKOPOLIS     +     01", 16, PINK, true)
	label(stack, "POWER PLANT", 49, CREAM, true)
	if finish:
		level.finish_text = label(stack, "", 23, MINT, true)
	else:
		label(stack, "Get the lights back on and open the exit.", 19, MINT, true)
		label(stack, "01    Glitch powers the red generator.\n02    Oynk kicks the ball onto the plate.\n03    Ride the gold lift to the relay.\n04    Run through the gate.", 18, CREAM)
		label(stack, "Arrows  Move     Shift  Sprint     J  Jump\nSpace  Action     1–8  Switch     B  Ball     R  Restart", 15, MUTED)
	var go := Button.new()
	go.custom_minimum_size = Vector2(0,55)
	go.text = "PLAY AGAIN     /     RETURN" if finish else "START RUN     /     RETURN"
	button_style(go, true)
	go.pressed.connect(level.restart_level if finish else level.begin_level)
	stack.add_child(go)
	return card

func build(p):
	level = p
	layer = 5
	bold.base_font = ThemeDB.fallback_font
	bold.variation_embolden = 0.65
	level.start_card = info_card(false)
	level.finish_card = info_card(true)
	level.finish_card.hide()
	add_child(dashboard)
	dashboard.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dashboard.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dashboard.hide()
	task = Panel.new()
	dashboard.add_child(task)
	task.position = Vector2(24,22)
	task.size = Vector2(612,102)
	task.add_theme_stylebox_override("panel", skin(INK,16))
	phase = label(task, "", 15, MINT, true)
	phase.position = Vector2(20,14)
	level.objective_label = label(task, "", 19, CREAM, true)
	level.objective_label.position = Vector2(20,42)
	for i in range(4):
		var bar := ColorRect.new()
		task.add_child(bar)
		bar.position = Vector2(20+144*i,82)
		bar.size = Vector2(139,4)
		stages.append(bar)
	stats = label(dashboard, "", 19, GOLD, true)
	stats.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	stats.position = Vector2(dashboard.size.x - 304,22)
	stats.custom_minimum_size = Vector2(280,54)
	stats.add_theme_stylebox_override("normal", skin(INK,14,12))
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast = label(dashboard, "", 18, MINT, true)
	toast.add_theme_stylebox_override("normal", skin(INK,12,10))
	toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
	toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	toast.position = Vector2(0,140)
	bearing = label(dashboard, "", 18, MINT, true)
	bearing.add_theme_stylebox_override("normal", skin(INK,10,9))
	dashboard.add_child(toggle)
	toggle.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	toggle.position = Vector2(dashboard.size.x - 165,84)
	toggle.size = Vector2(141,42)
	button_style(toggle)
	toggle.pressed.connect(toggle_controls)
	pad = preload("res://showcase/touch_pad.gd").new()
	pad.level = level
	dashboard.add_child(pad)
	pad.hide()
	var panel: VBoxContainer = p.status.get_parent()
	p.status.hide()
	p.energy_label.hide()
	panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	panel.add_theme_constant_override("separation", 7)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var roster: HBoxContainer = panel.get_child(1)
	control_row = p.sprint_button.get_parent()
	for row in [roster, control_row]:
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 7)
		for b in row.get_children():
			b.custom_minimum_size = Vector2(124,47)
			button_style(b)
			if row == roster:
				b.text = "%d   %s" % [selectors.size()+1, b.text]
				selectors.append(b)
	panel.size = Vector2(1041,101)
	panel.position = Vector2((dashboard.size.x - 1041) * 0.5, dashboard.size.y - 122)
	set_controls(false)
	if DisplayServer.is_touchscreen_available(): show_pad(true)

func toggle_controls():
	if DisplayServer.is_touchscreen_available() or pad.visible:
		show_pad(not pad.visible)
	else:
		set_controls(not control_row.visible)

func show_pad(enabled: bool):
	set_controls(false)
	pad.visible = enabled
	if enabled: toggle.text = "Hide controls"

func _unhandled_key_input(event):
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_T and dashboard.visible:
		show_pad(not pad.visible)
		get_viewport().set_input_as_handled()

func set_controls(enabled: bool):
	level.reset_movement_input()
	pad.hide()
	control_row.visible = enabled
	toggle.text = "Hide controls" if enabled else "Controls"
	var panel: VBoxContainer = level.status.get_parent()
	panel.size.y = 101 if enabled else 47
	panel.position.y = dashboard.size.y - 21 - panel.size.y

# The panel grows with a long hint instead of letting the text run past it.
func fit_hint():
	task.size.x = maxf(612.0, level.objective_label.get_minimum_size().x+40.0)

func update_display():
	var p = level
	var step := 3 if p.upper_relay else 2 if p.circuit_latched else 1 if p.powered else 0
	phase.text = "POWER PLANT     /     0%d    %s" % [step+1, GROUPS[step]]
	for i in range(4):
		stages[i].color = MINT if i < step else PINK if i == step else Color("334361")
	var hint: String = p.yard_hint()
	if hint.is_empty():
		p.objective_label.text = p.current_objective()
	else:
		phase.text = "POWER PLANT     /     EAST YARD"
		p.objective_label.text = hint
	fit_hint()
	stats.text = "%s     /     %02d ENERGY" % [p.format_time(p.level_time), p.energy_tokens]
	toast.visible = p.notice_left > 0
	if toast.text != p.notice:
		toast.text = p.notice
		toast.reset_size()
		toast.position.x = (dashboard.size.x - toast.size.x)/2
	for i in range(selectors.size()):
		var b := selectors[i]
		var style := accent if i == p.selected else plain
		if b.get_theme_stylebox("normal") != style:
			button_style(b, i == p.selected)
	# Relative to the fixed camera axes so a distant target stays findable.
	var dest: Vector3 = p.yard.target_ring.position
	var offset := Vector2(dest.x-p.hero.position.x, dest.z-p.hero.position.z)
	bearing.visible = offset.length() > 4.6
	if bearing.visible:
		var angle := roundi(offset.angle() / (PI/4.0))
		var arrow: String = ["→","↘","↓","↙","←","↖","↑","↗"][posmod(angle,8)]
		bearing.text = "%s   %s   %.0f m" % [arrow, ["Power","Plate" if p.yard.aiming else "Ball","Lift","Exit"][step], offset.length()]
		bearing.reset_size()
		bearing.position = dashboard.size * 0.5 + offset.normalized() * Vector2(315,188) - bearing.size * 0.5
		if p.yard.aiming:
			bearing.position.x += 101
