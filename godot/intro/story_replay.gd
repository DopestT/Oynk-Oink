extends CanvasLayer

const OPENING: = "res://intro/opening_3d.tscn"
const EXPANDED: = ["daily_grind", "service_alley", "morning_rush", "quiet_junction", "tram_depot", "three_street_switch", "loading_bay", "crate_maze", "freight_lift", "boot_room", "server_loop", "arcade_blackout", "soundcheck", "parade_fork", "grandstand", "sorting_pen", "crane_crossing", "breaker_yard", "first_burrow", "two_mouth_tunnel", "pump_station", "counterweight_cellar", "escapement_walk", "clock_tower", "expanded_domino_engine"]
var return_path: = ""
var button: Button

func _ready() -> void :
	layer = 4
	button = Button.new()
	button.name = "ReplayOpening"
	button.text = "Story"
	button.tooltip_text = "Replay opening; return to the start of this map."
	button.focus_mode = Control.FOCUS_NONE
	add_child(button)
	button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	button.offset_left = -104
	button.offset_right = -20
	button.offset_top = 20
	button.offset_bottom = 65
	button.pressed.connect(replay)
	button.hide()

func _process(_delta: float) -> void :
	var scene: = get_tree().current_scene
	button.visible = is_instance_valid(scene) and scene.scene_file_path.get_file().get_basename() in EXPANDED

func replay() -> void :
	var scene: = get_tree().current_scene
	if not is_instance_valid(scene) or not scene.scene_file_path.get_file().get_basename() in EXPANDED: return
	return_path = scene.scene_file_path
	get_tree().call_deferred("change_scene_to_file", OPENING)

func take_return() -> String:
	var path: = return_path
	return_path = ""
	return path
