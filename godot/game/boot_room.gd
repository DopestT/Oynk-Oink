extends "res://game/cyber_contact.gd"
const Ledger = preload("res://game/chapter_progress.gd")
var ledger: RefCounted
var may_run: = false
var pass_saved: = false

func _ready() -> void :
	ledger = Ledger.new()
	may_run = ledger.open() == OK and ledger.can_enter("cyber", 1)
	super._ready()
	if not may_run:
		status.text = "Collect the Warehouse core to enter Boot Room."
		kick_button.disabled = true

func make_room() -> void :
	super.make_room()
	core.mesh = BoxMesh.new()
	(core.mesh as BoxMesh).size = Vector3(0.31, 0.32, 0.16)
	core.scale = Vector3.ONE

func responsive_cyber_hud() -> bool:
	return true

func make_ui() -> void :
	super.make_ui()
	next_button.text = "Next: Server Loop"
	for child in actions.get_children():
		if child is Button and child.text == "Warehouse":
			child.hide()

func _physics_process(delta: float) -> void :
	if may_run:
		super._physics_process(delta)

func restart() -> void :
	pass_saved = false
	super.restart()

func circuit_pickup_text() -> String:
	return "Boot circuit restored. Pick up the ramp pass."

func circuit_clear_text() -> String:
	return "Boot pass recorded. Server Loop opens once saved."

func record_cyber_clear(_ms: int) -> Error:
	var code: Error = ledger.record_clear("cyber", 1)
	pass_saved = code == OK
	if pass_saved: glitch.action(&"Celebrate", 1.1)
	return code

func open_festival() -> void :
	if pass_saved or (may_run and ledger.can_enter("cyber", 2)):
		get_tree().change_scene_to_file("res://server_loop.tscn")

func update_hud() -> void :
	score.text = ("04 · CYBER / 1 OF 3\nBOOT ROOM\n%d/3 TERMINALS" if cyber_hud_narrow else "04 · CYBER  /  1 OF 3\nBOOT ROOM  ·  %d/3 TERMINALS") % linked
	next_button.visible = may_run and (pass_saved or ledger.can_enter("cyber", 2))
