extends "res://game/coffee_contact.gd"
const Ledger = preload("res://game/chapter_progress.gd")
var ledger: RefCounted
var ledger_ok: = false
var narrow_day: = false
var original_status_size: = 20

func _ready() -> void :
	ledger = Ledger.new()
	ledger_ok = ledger.open() == OK
	super._ready()
	original_status_size = status.get_theme_font_size("font_size")
	get_viewport().size_changed.connect(fit_daily)
	fit_daily()

func fit_daily() -> void :
	var dim: = get_viewport().get_visible_rect().size
	narrow_day = dim.x < 620
	var title: = hud.get_child(0) as Label
	title.add_theme_font_size_override("font_size", 17 if narrow_day else (38 if phone_hud() else 23))
	score.add_theme_font_size_override("font_size", 17 if narrow_day else (31 if phone_hud() else 25))
	status.add_theme_font_size_override("font_size", 15 if narrow_day else original_status_size)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if narrow_day or phone_hud() else TextServer.AUTOWRAP_OFF
	for control in actions.get_children():
		if control is Label: control.visible = not narrow_day and not phone_hud()
		if control is Button and (control == kick_button or control == next_button or control.text.begins_with("Retry")):
			control.custom_minimum_size.x = 72 if narrow_day else (233 if phone_hud() and control == kick_button else (140 if phone_hud() else (132 if control != next_button else 0)))
			if control == kick_button: control.text = "Kick" if narrow_day else ("KICK" if phone_hud() else "Kick  [Space]")
			elif control != next_button: control.text = "Retry" if narrow_day or phone_hud() else "Retry  [R]"
			else: control.text = "Next map" if narrow_day else "Next: Service Alley"
	if is_instance_valid(director):
		director.label.add_theme_font_size_override("font_size", 15 if narrow_day else (28 if phone_hud() else 22))
		director.camera_button.custom_minimum_size.x = 100 if narrow_day else (182 if phone_hud() else 0)
		director.camera_button.add_theme_font_size_override("font_size", 14 if narrow_day else (28 if phone_hud() else 16))
	fit_daily_camera()
	update_hud()

func fit_daily_camera() -> void :
	if not narrow_day: return
	var size_now: = get_viewport().get_visible_rect().size
	camera.position.x = 0.0
	camera.look_at(Vector3.ZERO)
	camera.size = maxf(14.6, 16.65 / maxf(0.45, size_now.x / maxf(1.0, size_now.y)))

func _physics_process(delta: float) -> void :
	super._physics_process(delta)
	fit_daily_camera()

func make_room() -> void :
	super.make_room()

	var pennant: = PrismMesh.new()
	(core as MeshInstance3D).mesh = pennant
	core.scale = Vector3(0.63, 0.42, 0.2)
	var plate: = Art.box(self, Vector3(CORE_SPOT.x, 0.07, CORE_SPOT.z), Vector3(0.84, 0.08, 0.69), TEAL)
	plate.name = "PickupDeskExit"

func make_ui() -> void :
	super.make_ui()
	next_button.text = "Next: Service Alley"
	var replay_intro: = actions.get_children().filter( func(b): return b is Button and (b.text == "Replay story" or b.text == "Story"))
	for b in replay_intro:

		b.hide()

func kick_rejection_hint(reason: StringName) -> String:
	match reason:
		&"too_far":
			return "Move closer to the bean, then kick."
		&"too_close":
			return "Back up a step to make room for the kick."
		&"moving":
			return "Wait for the bean to stop, then kick."
	return super.kick_rejection_hint(reason)

func record_coffee_clear() -> Error:
	if not ledger_ok:
		return ERR_FILE_CORRUPT
	return ledger.record_clear("coffee", 1)

func coffee_finish_text(saved: Error) -> String:
	var maps: = get_tree().root.get_node_or_null("ChapterReplay")
	if saved == OK and is_instance_valid(maps) and maps.replay_path == scene_file_path:
		return "Replay clear. Continue returns to your campaign checkpoint."
	return "Delivery door opened. You can enter Service Alley." if saved == OK else "Door reached, but the checkpoint did not save. Retry to save it."

func open_traffic() -> void :
	if ledger_ok and ledger.can_enter("coffee", 2):
		get_tree().change_scene_to_file("res://service_alley.tscn")

func update_hud() -> void :
	super.update_hud()
	workshop_button.hide()
	var title: = hud.get_child(0) as Label
	if narrow_day:
		title.text = "01 · THE DAILY GRIND"
		score.text = "%d/7 FELL · %d %s" % [toppled.count(true), kicks, "KICK" if kicks == 1 else "KICKS"]
	elif phone_hud():
		title.text = "THE DAILY GRIND  ·  1/3"
	else:
		title.text = "OINKOYNK  /  CHAIN REACTION"
		score.text = "01 · COFFEE  /  1 OF 3\nTHE DAILY GRIND  ·  %d/7 FELL  ·  %d KICKS" % [toppled.count(true), kicks]
	if unlocked and not complete and status.text.begins_with("All seven"):
		status.text = "All seven fell. Walk to the open delivery door."
	next_button.visible = ledger_ok and ledger.can_enter("coffee", 2)

func coffee_map_awards_core() -> bool:
	return false
