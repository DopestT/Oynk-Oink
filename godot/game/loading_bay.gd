extends "res://game/warehouse_contact.gd"
const Ledger = preload("res://game/chapter_progress.gd")
var ledger: RefCounted
var allowed: = false
var saved_pass: = false

func _ready() -> void :
	ledger = Ledger.new()
	allowed = ledger.open() == OK and ledger.can_enter("warehouse", 1)
	super._ready()
	if not allowed:
		status.text = "Collect the Traffic core to enter Loading Bay."
		kick_button.disabled = true
		smash_button.disabled = true

func make_room() -> void :
	super.make_room()
	core.mesh = BoxMesh.new()
	(core.mesh as BoxMesh).size = Vector3(0.3, 0.35, 0.18)
	core.scale = Vector3.ONE

func responsive_warehouse_hud() -> bool:
	return true

func make_ui() -> void :
	super.make_ui()
	next_button.text = "Next: Crate Maze"
	for c in actions.get_children():
		if c is Button and c.text == "Traffic Tangle":
			c.hide()

func _physics_process(delta: float) -> void :
	if allowed:
		super._physics_process(delta)

func restart() -> void :
	saved_pass = false
	super.restart()

func record_warehouse_clear() -> Error:
	var error: Error = ledger.record_clear("warehouse", 1)
	saved_pass = error == OK
	return error

func warehouse_finish_text(saved: Error) -> String:
	if saved == OK: pork.action(&"Celebrate", 1.13)
	return "Loading pass saved. Crate Maze is open." if saved == OK else "The pass could not save. Retry this map to save."

func warehouse_pickup_text() -> String:
	return "Chain complete. Pick up the loading pass."

func open_cyber() -> void :
	if saved_pass or (allowed and ledger.can_enter("warehouse", 2)):
		get_tree().change_scene_to_file("res://crate_maze.tscn")

func update_hud() -> void :
	var tiles: = toppled.count(true)
	score.text = ("03 · WAREHOUSE / 1 OF 3\nLOADING BAY\n%s/2 CRATES · %s/7 TILES" if warehouse_hud_narrow else "03 · WAREHOUSE  /  1 OF 3\nLOADING BAY  ·  %s/2 CRATES  ·  %s/7 TILES") % [crate_hits, tiles]
	next_button.visible = allowed and (saved_pass or ledger.can_enter("warehouse", 2))
