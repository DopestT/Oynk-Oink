extends PanelContainer

var stage: Node
var title: Label
var card: PanelContainer
var words: Label
var retry: Button
var hint: Label
var verbs: Array
var labels: Array
var next_caption: String
var room_width: float = -1
var previous_clear: = false

func mount(a: Node, action_buttons: Array, compact_labels: Array, dest: String) -> void :
	stage = a
	verbs = action_buttons
	labels = compact_labels
	next_caption = dest
	title = a.hud.get_child(0)
	for control in a.actions.get_children():
		if control is Label: hint = control
		elif control is Button and control.text.begins_with("Retry"): retry = control
	a.status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	a.status.add_theme_font_size_override("outline_size", 5)
	a.status.add_theme_color_override("font_outline_color", Color("#101523"))
	card = self
	card.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var plate: = StyleBoxFlat.new()
	plate.bg_color = Color("#121929ef")
	plate.border_color = Color("#6c604f")
	plate.set_border_width_all(1)
	plate.set_corner_radius_all(7)
	plate.content_margin_left = 12
	plate.content_margin_right = 12
	plate.content_margin_top = 5
	plate.content_margin_bottom = 5
	card.add_theme_stylebox_override("panel", plate)
	a.hud.add_child(card)
	a.hud.move_child(card, a.status.get_index())
	words = Label.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(words)
	a.get_viewport().size_changed.connect(fit_from_stage)
	fit(false)

func fit_from_stage() -> void :
	fit(stage.complete)

func fit(cleared: bool) -> void :
	var w: float = stage.get_viewport().get_visible_rect().size.x
	if w == room_width and cleared == previous_clear: return
	room_width = w
	previous_clear = cleared
	var narrow: = w < 760
	var very_narrow: = w < 425
	title.add_theme_font_size_override("font_size", 17 if narrow else 23)
	stage.score.add_theme_font_size_override("font_size", 14 if very_narrow else (17 if narrow else 25))
	stage.status.add_theme_font_size_override("font_size", 16 if narrow else 20)
	words.add_theme_font_size_override("font_size", 13 if very_narrow else 16)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if narrow else TextServer.AUTOWRAP_OFF
	card.custom_minimum_size.x = clampf(w - 44.0, 168.0, 450.0) if narrow else 405.0
	hint.visible = not narrow
	retry.text = "Retry" if narrow else "Retry  [R]"
	retry.custom_minimum_size.x = 72 if narrow else 132
	for i in range(verbs.size()):
		var control: Button = verbs[i]
		control.text = labels[i] if narrow else (("Kick  [Space]" if labels[i] == "Kick" else labels[i] + " [E]"))
		control.custom_minimum_size.x = 83 if narrow else 132
		control.visible = not cleared
	var next: Button = stage.next_button

	if not next.text.begins_with("Continue"):
		next.text = "Next" if very_narrow else "Next: " + next_caption

func refresh(name_text: String, rule: String, meter: String, lost: String, ready: bool, cleared: bool, banked: bool, earned_this_run: bool) -> void :
	fit(cleared)
	var content: = "OPTIONAL · " + name_text + "\n" + rule + "\n" + meter
	var tint: = Color("#ead9b5")
	if cleared:
		content = name_text.to_upper() + ("\nEarned · saved" if earned_this_run else ("\nMark already on file" if banked else "\nCore saved · retry for the mark"))
		tint = Color("#ffdc91") if banked else Color("#d2ddec")
	elif not lost.is_empty():
		content = "OPTIONAL · " + name_text + "\n" + lost + "\nNormal clear still open."
		tint = Color("#ffcfbf")
	elif ready:
		content = "OPTIONAL · " + name_text + "\nGoal met · collect the core"
		tint = Color("#a4ead6")
	if words.text != content: words.text = content
	if words.modulate != tint: words.modulate = tint
