extends CanvasLayer

const Catalog = preload("res://game/chapter_catalog.gd")
const Ledger = preload("res://game/chapter_progress.gd")
const GOLD: = Color("#ffd38d")
const MINT: = Color("#a2ead7")
const INK: = Color("#1a1d2c")
const INSET: = Color("#252c43")
const FAINT: = Color("#b7bfd6")

var opener: Button
var sheet: Control
var panel: PanelContainer
var menu_body: VBoxContainer
var header: Label
var context: Label
var status_line: Label
var groups: GridContainer
var group_buttons: Array[Button] = []
var map_rows: VBoxContainer
var map_buttons: Array[Button] = []
var resume_button: Button
var close_button: Button
var scroll: ScrollContainer
var profile: RefCounted
var open_code: Error = ERR_UNAVAILABLE
var is_open: = false
var was_paused: = false
var selected: = 0
var replay_path: = ""
var replay_next: Button
var changing: = false

func _ready() -> void :
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	opener = Button.new()
	opener.name = "ChapterMaps"
	opener.text = "Maps"
	opener.tooltip_text = "Browse cleared maps or continue the campaign."
	opener.focus_mode = Control.FOCUS_NONE
	add_child(opener)
	opener.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	opener.offset_left = -104
	opener.offset_right = -20
	opener.offset_top = 70
	opener.offset_bottom = 115
	opener.pressed.connect(show_maps)
	opener.hide()
	build_sheet()
	get_viewport().size_changed.connect(fit_sheet)
	get_tree().scene_changed.connect(scene_ready)
	scene_ready()

func scene_ready() -> void :
	var scene: = get_tree().current_scene
	var at: = scene.scene_file_path if is_instance_valid(scene) else ""
	var pos: = Catalog.locate(at)
	opener.visible = pos.x >= 0 or at == Catalog.FINALE
	replay_next = null
	changing = false
	if at == replay_path and pos.x >= 0:

		replay_next = scene.get("next_button") as Button
		if is_instance_valid(replay_next):
			for record in replay_next.pressed.get_connections():
				replay_next.pressed.disconnect(record.callable)
			replay_next.pressed.connect(resume_campaign)
	opener.text = "Replay" if at == replay_path and not replay_path.is_empty() else "Maps"
	fit_opener()

func _process(_delta: float) -> void :
	if is_instance_valid(replay_next):
		var label: = "Continue" if get_viewport().get_visible_rect().size.x < 620 else "Continue campaign"
		if replay_next.text != label: replay_next.text = label

func _input(event: InputEvent) -> void :
	if is_open and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		hide_maps()

func theme_box(bg: Color, border: Color = Color.TRANSPARENT) -> StyleBoxFlat:
	var box: = StyleBoxFlat.new()
	box.bg_color = bg
	box.set_corner_radius_all(11)
	box.set_border_width_all(1)
	box.border_color = border
	box.content_margin_left = 12
	box.content_margin_right = 12
	box.content_margin_top = 5
	box.content_margin_bottom = 5
	return box

func styled_label(parent: Node, caption: String, font_size: int, tint: Color) -> Label:
	var label: = Label.new()
	label.text = caption
	label.modulate = tint
	label.add_theme_font_size_override("font_size", font_size)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	return label

func styled_button(parent: Node, caption: String, outline: = false) -> Button:
	var button: = Button.new()
	button.text = caption
	button.custom_minimum_size.y = 48
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.add_theme_font_size_override("font_size", 16)
	button.add_theme_stylebox_override("normal", theme_box(Color("#323d58") if outline else INSET, Color("#596481") if outline else Color("#363f5a")))
	button.add_theme_stylebox_override("hover", theme_box(Color("#465572"), MINT))
	button.add_theme_stylebox_override("pressed", theme_box(Color("#32594f"), MINT))
	button.add_theme_stylebox_override("disabled", theme_box(Color("#222537"), Color("#2d3451")))
	button.add_theme_color_override("font_disabled_color", Color("#a3a9be"))
	parent.add_child(button)
	return button

func build_sheet() -> void :
	sheet = Control.new()
	sheet.name = "CampaignMapSheet"
	add_child(sheet)
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade: = ColorRect.new()
	shade.color = Color("#0b101cdd")
	sheet.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var outer: = MarginContainer.new()
	sheet.add_child(outer)
	outer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sheet.set_meta(&"outer", outer)
	var center: = CenterContainer.new()
	outer.add_child(center)
	panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", theme_box(INK, Color("#64738b")))
	center.add_child(panel)
	var padding: = MarginContainer.new()
	panel.add_child(padding)
	for side in ["top", "bottom", "left", "right"]:
		padding.add_theme_constant_override("margin_" + side, 11)
	menu_body = VBoxContainer.new()
	menu_body.add_theme_constant_override("separation", 8)
	padding.add_child(menu_body)
	header = styled_label(menu_body, "CAMPAIGN MAPS", 25, GOLD)
	context = styled_label(menu_body, "", 15, FAINT)
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	menu_body.add_child(scroll)
	var content: = VBoxContainer.new()
	content.add_theme_constant_override("separation", 9)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(content)
	groups = GridContainer.new()
	groups.columns = 4
	groups.add_theme_constant_override("h_separation", 5)
	groups.add_theme_constant_override("v_separation", 5)
	content.add_child(groups)
	for i in range(Catalog.DISTRICTS.size()):
		var tab: = styled_button(groups, Catalog.DISTRICTS[i])
		tab.toggle_mode = true
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.pressed.connect(select_chapter.bind(i))
		group_buttons.append(tab)
	status_line = styled_label(content, "", 16, MINT)
	map_rows = VBoxContainer.new()
	map_rows.add_theme_constant_override("separation", 5)
	content.add_child(map_rows)
	for i in range(3):
		var item: = styled_button(map_rows, "", true)
		item.alignment = HORIZONTAL_ALIGNMENT_LEFT
		item.custom_minimum_size.y = 51
		item.pressed.connect(request_replay.bind(i))
		map_buttons.append(item)
	var foot: = HBoxContainer.new()
	menu_body.add_child(foot)
	close_button = styled_button(foot, "Back")
	close_button.custom_minimum_size.x = 72
	close_button.pressed.connect(hide_maps)
	resume_button = styled_button(foot, "Continue campaign", true)
	resume_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	resume_button.pressed.connect(resume_campaign)
	sheet.hide()
	fit_sheet()

func fit_opener() -> void :
	var scene: = get_tree().current_scene
	var below_daily: = is_instance_valid(scene) and scene.scene_file_path == Catalog.path(0, 0) and get_viewport().get_visible_rect().size.x < 620
	opener.offset_top = 120 if below_daily else 70
	opener.offset_bottom = opener.offset_top + 45

func fit_sheet() -> void :
	fit_opener()
	var width: = get_viewport().get_visible_rect().size.x
	var height: = get_viewport().get_visible_rect().size.y
	var narrow: = width < 620
	var outer: = sheet.get_meta(&"outer") as MarginContainer
	for side in ["top", "bottom", "left", "right"]: outer.add_theme_constant_override("margin_" + side, 10 if narrow else 22)
	panel.custom_minimum_size = Vector2(minf(720.0, width - (20.0 if narrow else 44.0)), minf(650.0, height - (20.0 if narrow else 44.0)))
	groups.columns = 2 if narrow else 4
	header.add_theme_font_size_override("font_size", 21 if narrow else 25)

func show_maps() -> void :
	if changing or is_open or not opener.visible: return
	profile = Ledger.new()
	open_code = profile.open()
	var scene: = get_tree().current_scene
	var point: = Catalog.locate(scene.scene_file_path)
	selected = point.x if point.x >= 0 else 7
	was_paused = get_tree().paused
	get_tree().paused = true
	is_open = true
	sheet.show()
	select_chapter(selected)
	scroll.scroll_vertical = 0
	close_button.grab_focus()

func hide_maps() -> void :
	if not is_open: return
	is_open = false
	sheet.hide()
	get_tree().paused = was_paused

func select_chapter(chapter: int) -> void :
	if not is_open or chapter < 0 or chapter >= Catalog.DISTRICTS.size(): return
	selected = chapter
	for i in range(group_buttons.size()): group_buttons[i].set_pressed_no_signal(i == selected)
	if open_code != OK:
		context.text = "Campaign save could not be read. Replay is unavailable."
	else:
		context.text = "Replay won’t move your campaign checkpoint. Starting another map restarts any unsaved attempt."
	var count: = int(profile.levels[Ledger.ORDER[selected]]) if open_code == OK else 0
	var hero: String = Catalog.CREW[selected]
	var district: String = Catalog.DISTRICTS[selected]
	var suffix: = ""
	if open_code == OK and not Catalog.MARKS[selected].is_empty():
		var mark: Array = Catalog.MARKS[selected]
		if profile.get(mark[0]): suffix = " · " + str(mark[1]) + " earned"
	status_line.text = "%s / %s · %d/3 cleared%s" % [district, hero, count, suffix]
	for i in range(map_buttons.size()):
		var can: = open_code == OK and Catalog.cleared(profile, selected, i)
		var path: = Catalog.path(selected, i)
		var verdict: = "CURRENT REPLAY" if path == replay_path else ("REPLAY" if can else ("CAMPAIGN" if open_code == OK and profile.can_enter(Ledger.ORDER[selected], i + 1) else "LOCKED"))
		var title: String = Catalog.TITLES[selected][i]
		map_buttons[i].text = "%02d  %s   ·   %s" % [i + 1, title, verdict]
		map_buttons[i].disabled = not can or path == replay_path
	resume_button.disabled = open_code != OK

func request_replay(map: int) -> void :
	if changing or not is_open: return
	var current: = Ledger.new()
	if current.open() != OK or not Catalog.cleared(current, selected, map): return
	var dest: = Catalog.path(selected, map)
	if replay_path == dest: return
	changing = true
	replay_path = dest
	hide_maps()
	get_tree().call_deferred("change_scene_to_file", dest)

func resume_campaign() -> void :
	if changing: return
	var current: = Ledger.new()
	if current.open() != OK: return
	changing = true
	replay_path = ""
	hide_maps()
	get_tree().call_deferred("change_scene_to_file", Catalog.ENTRY)
