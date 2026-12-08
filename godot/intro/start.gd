extends Node
const INTRO: = "res://intro/opening.tscn"
const COFFEE: = "res://main.tscn"
const SEEN_FILE: = "user://story.cfg"

static func seen() -> bool:
	var cfg: = ConfigFile.new()
	return cfg.load(SEEN_FILE) == OK and bool(cfg.get_value("story", "intro_seen", false))

static func mark_seen() -> Error:
	var cfg: = ConfigFile.new()
	cfg.load(SEEN_FILE)
	cfg.set_value("story", "intro_seen", true)
	return cfg.save(SEEN_FILE)

func _ready() -> void :
	get_tree().call_deferred("change_scene_to_file", COFFEE if seen() or OS.has_feature("coffee_playtest") else INTRO)
