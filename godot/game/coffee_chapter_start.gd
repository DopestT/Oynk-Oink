extends Node
const Ledger = preload("res://game/chapter_progress.gd")
const Catalog = preload("res://game/chapter_catalog.gd")

func _ready() -> void :
	var ledger: = Ledger.new()
	var opened: = ledger.open_launch()
	get_tree().call_deferred("change_scene_to_file", Catalog.resume(ledger, opened))
