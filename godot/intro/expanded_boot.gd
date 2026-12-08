extends Node
const Ledger = preload("res://game/chapter_progress.gd")
const OPENING: = "res://intro/opening_3d.tscn"
const CAMPAIGN: = "res://coffee_chapter_start.tscn"
const PREF: = "user://story_expanded.cfg"

static func read_preferences() -> ConfigFile:
	var cfg: = ConfigFile.new()
	cfg.load(PREF)
	return cfg

static func seen() -> bool:
	return bool(read_preferences().get_value("opening", "seen", false))

static func reduced() -> bool:
	return bool(read_preferences().get_value("opening", "reduced_motion", false))

static func save_state(watched: bool, motion: bool) -> Error:
	var cfg: = read_preferences()
	cfg.set_value("opening", "seen", watched or cfg.get_value("opening", "seen", false))
	cfg.set_value("opening", "reduced_motion", motion)
	return cfg.save(PREF)

func _ready() -> void :
	var d: = Ledger.new()
	var read: = d.open_launch()
	var existing: = read != OK
	if read == OK:
		for district in Ledger.ORDER:
			if d.levels[district] > 0 or d.preserved_cores[district]:
				existing = true
				break
	get_tree().call_deferred("change_scene_to_file", CAMPAIGN if seen() or existing else OPENING)
