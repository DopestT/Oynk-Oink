extends "res://game/traffic.gd"
const Ledger = preload("res://game/chapter_progress.gd")
var ledger: RefCounted
var may_run: = false
var checkpoint_saved: = false
var branch_guide: Node3D

func _ready() -> void :
	ledger = Ledger.new()
	may_run = ledger.open() == OK and ledger.can_enter("traffic", 1)
	super._ready()
	if not may_run:
		status.text = "Recover Coffee’s core to open Quiet Junction."
		redirect_button.disabled = true
		kick_button.disabled = true

func responsive_traffic_hud() -> bool:
	return true

func polished_contact() -> bool:
	return true

func make_room() -> void :
	super.make_room()
	(core as MeshInstance3D).mesh = BoxMesh.new()
	(core.mesh as BoxMesh).size = Vector3(0.28, 0.37, 0.21)
	core.scale = Vector3.ONE

	branch_guide = Node3D.new()
	branch_guide.name = "PlannedBranch"
	add_child(branch_guide)
	var heading: Vector3 = (RECEIVER - JUNCTION).normalized()
	var yaw: float = atan2( - heading.z, heading.x)
	for i in range(1, 8):
		var chevron: = Node3D.new()
		branch_guide.add_child(chevron)
		chevron.position = JUNCTION.lerp(RECEIVER, float(i) / 8.0) + Vector3.UP * 0.093
		chevron.rotation.y = yaw
		readout.bar(chevron, Vector3(0, 0, - 0.081), Vector3(0.23, 0.024, 0.055), - 0.69, Readout.AMBER)
		readout.bar(chevron, Vector3(0, 0, 0.081), Vector3(0.23, 0.024, 0.055), 0.69, Readout.AMBER)
	branch_guide.hide()

func make_ui() -> void :
	super.make_ui()
	next_button.text = "Next: Tram Depot"
	for c in actions.get_children():
		if c is Button and c.text == "Coffee":
			c.hide()

func _physics_process(delta: float) -> void :
	if may_run:
		super._physics_process(delta)
		if traffic_hud_narrow:
			var view: = get_viewport().get_visible_rect().size
			camera.position = CAMERA_HOME
			camera.look_at(Vector3.ZERO)
			camera.size = maxf(14.6, 16.65 / maxf(0.45, view.x / maxf(1.0, view.y)))

func restart() -> void :
	checkpoint_saved = false
	super.restart()

func record_traffic_clear() -> Error:
	var code: Error = ledger.record_clear("traffic", 1)
	checkpoint_saved = code == OK
	return code

func dispatch_ready_text() -> String:
	return "Receiver online. Pick up the dispatcher’s pass."

func open_warehouse() -> void :
	if checkpoint_saved or (may_run and ledger.can_enter("traffic", 2)):
		get_tree().change_scene_to_file("res://tram_depot.tscn")

func update_hud() -> void :
	score.text = ("02 · TRAFFIC / 1 OF 3\nQUIET JUNCTION\n%d KICKS" if traffic_hud_narrow else "02 · TRAFFIC   /   1 OF 3\nQUIET JUNCTION   ·   %d KICKS") % kicks
	next_button.visible = may_run and (checkpoint_saved or ledger.can_enter("traffic", 2))
	if is_instance_valid(branch_guide):
		branch_guide.visible = may_run and readout.cue == Readout.Cue.SELECTED and not routed and not unlocked
		if branch_guide.visible and readout.label.text != "BRANCH PLANNED":
			readout.label.text = "BRANCH PLANNED"
