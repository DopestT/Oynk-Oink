extends CanvasLayer

signal selection_changed(finish: String)
const Preview = preload("res://game/bean_preview.gd")
const PATH: = "user://bean-workshop.cfg"
const CLASSIC: = "classic"
const MINT: = "mint"
const COPPER: = "copper_preview"
const MAIN: = {CLASSIC: Color("#60b6f4"), MINT: Color("#42ba8e"), COPPER: Color("#d67657")}
const GLEAM: = {CLASSIC: Color("#a7e6ff"), MINT: Color("#c9f9bb"), COPPER: Color("#fbe7bb")}
const NAVY: = Color("#151f33")
const MUTE: = Color("#b1c1d8")
const CREAM: = Color("#fff3d6")
const GOLD: = Color("#ffc773")

var earned: = false
var selected: = CLASSIC
var persist: = true
var phone_mode: = false
var root: ColorRect
var leave: Button
var footer: Label
var buttons: Dictionary = {}
var grid: GridContainer
var was_paused: = false

func _ready() -> void :
	layer = 12
	process_mode = Node.PROCESS_MODE_ALWAYS
	build()
	root.hide()

func read_choice() -> String:
	var file: = ConfigFile.new()
	if persist and earned and file.load(PATH) == OK and file.get_value("bean", "finish", "") == MINT:
		return MINT
	return CLASSIC

func sync_clear(cleared: bool) -> void :
	if cleared == earned:
		return
	earned = cleared
	selected = read_choice()
	refresh()
	selection_changed.emit(selected)

func select_finish(finish: String) -> Error:
	if not earned or (finish != CLASSIC and finish != MINT):
		return ERR_UNAUTHORIZED
	if selected == finish:
		return OK
	if persist:
		var file: = ConfigFile.new()
		file.set_value("bean", "finish", finish)
		if file.save(PATH) != OK:
			footer.text = "Couldn't save your finish. Your current finish is unchanged."
			return ERR_CANT_CREATE
	selected = finish
	refresh()
	selection_changed.emit(selected)
	return OK

func open() -> void :
	if not earned or root.visible:
		return
	was_paused = get_tree().paused
	get_tree().paused = true
	refresh()
	root.show()
	leave.grab_focus()

func close() -> void :
	if not root.visible:
		return
	root.hide()
	get_tree().paused = was_paused

func _input(event: InputEvent) -> void :
	if is_instance_valid(root) and root.visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()

func _exit_tree() -> void :
	if is_instance_valid(root) and root.visible:
		get_tree().paused = was_paused

func plate(color: Color, outline: Color, edge: int, pad: int) -> StyleBoxFlat:
	var p: = StyleBoxFlat.new()
	p.bg_color = color
	p.border_color = outline
	p.set_border_width_all(edge)
	p.set_corner_radius_all(15)
	p.set_content_margin_all(pad)
	return p

func line(value: String, size_px: int, tone: Color) -> Label:
	var label: = Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", size_px)
	label.add_theme_color_override("font_color", tone)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

func button_skin(button: Button, main: Color, line_color: Color) -> void :
	button.custom_minimum_size.y = 100 if phone_mode else 52
	button.add_theme_font_size_override("font_size", 28 if phone_mode else 21)
	button.add_theme_stylebox_override("normal", plate(main, line_color, 1, 8))
	button.add_theme_stylebox_override("hover", plate(main.lightened(0.16), line_color, 1, 8))
	button.add_theme_stylebox_override("pressed", plate(main.lightened(0.25), line_color, 1, 8))
	button.add_theme_stylebox_override("disabled", plate(main.darkened(0.23), Color(line_color, 0.35), 1, 8))
	button.add_theme_stylebox_override("focus", plate(Color.TRANSPARENT, GOLD, 2, 8))
	button.add_theme_color_override("font_color", CREAM)
	button.add_theme_color_override("font_disabled_color", MUTE)

func build() -> void :
	root = ColorRect.new()
	root.color = Color(0.037, 0.061, 0.116, 0.91)
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bounds: = MarginContainer.new()
	root.add_child(bounds)
	bounds.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["top", "bottom", "left", "right"]:
		bounds.add_theme_constant_override("margin_" + side, 22)
	var scroll: = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	bounds.add_child(scroll)
	var center: = CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	var shell: = PanelContainer.new()
	shell.add_theme_stylebox_override("panel", plate(Color("#1b2941"), Color("#6b5670"), 1, 25))
	center.add_child(shell)
	var body: = VBoxContainer.new()
	body.add_theme_constant_override("separation", 11)
	shell.add_child(body)
	var row: = HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	body.add_child(row)
	var brand: = line("OINKOYNK   /   COFFEE CATASTROPHE", 17, GOLD)
	brand.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	brand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(brand)
	leave = Button.new()
	leave.text = "Back to game"
	button_skin(leave, Color("#34435c"), Color("#79687e"))
	leave.pressed.connect(close)
	row.add_child(leave)
	body.add_child(line("Bean Workshop", 37, CREAM))
	var subtitle: = line("Change the finish. Keep the same kick.", 20, MUTE)
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(subtitle)
	grid = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	body.add_child(grid)
	add_card(CLASSIC, "Steel Blue", "STANDARD", "The original steel bean.")
	add_card(MINT, "Mint Café", "EARNED IN COFFEE", "Unlocked by recovering the first core.")
	add_card(COPPER, "Copper Roast", "SUPPORTER PACK PREVIEW", "Concept only. Nothing is for sale here.")
	footer = line("", 18, MUTE)
	footer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(footer)
	root.resized.connect(resize_grid)
	resize_grid()
	refresh()

func resize_grid() -> void :
	if is_instance_valid(grid):
		grid.columns = 3 if root.size.x >= 880.0 else (2 if root.size.x >= 600.0 else 1)

func add_card(id: String, title: String, badge: String, desc: String) -> void :
	var shell: = PanelContainer.new()
	shell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shell.custom_minimum_size.x = 211
	shell.add_theme_stylebox_override("panel", plate(NAVY, Color(MAIN[id], 0.38), 1, 14))
	grid.add_child(shell)
	var col: = VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	shell.add_child(col)
	col.add_child(line(badge, 16 if phone_mode else 13, GLEAM[id]))
	var pic: = Preview.new()
	pic.main_tint = MAIN[id]
	pic.gleam = GLEAM[id]
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.custom_minimum_size.y = 100 if phone_mode else 145
	col.add_child(pic)
	col.add_child(line(title, 28, CREAM))
	var details: = line(desc, 23 if phone_mode else 17, MUTE)
	details.custom_minimum_size.y = 88 if phone_mode else 50
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(details)
	var b: = Button.new()
	button_skin(b, Color("#293952"), MAIN[id])
	buttons[id] = b
	b.pressed.connect( func(): select_finish(id))
	col.add_child(b)

func refresh() -> void :
	if not is_instance_valid(footer):
		return
	for id in [CLASSIC, MINT, COPPER]:
		var b: Button = buttons[id]
		b.disabled = id == COPPER or id == selected or (id == MINT and not earned)
		b.text = "Preview only" if id == COPPER else ("Equipped" if id == selected else ("Equip" if earned else "Locked"))
	footer.text = "Finishes don’t affect physics, scores, or level unlocks."
