extends RefCounted
# Every sound effect in one table. The files are drawn by tools/make_sounds.py.
# To make something louder or softer, change its number here: files all sit at the
# same loudness, so -8 means 8 dB under full. 6 dB is about twice as loud.
#
#   name: [files to pick from, dB, random pitch, follows the music's key]
const DIR := "res://sound/"
const TABLE := {
	# The pigs' feet
	"step_deck": [["step_deck_1","step_deck_2","step_deck_3","step_deck_4"], -14.0, 0.07, false],
	"step_metal": [["step_metal_1","step_metal_2","step_metal_3","step_metal_4"], -14.5, 0.07, false],
	"step_wood": [["step_wood_1","step_wood_2","step_wood_3","step_wood_4"], -13.0, 0.07, false],
	# Running feet in the runner levels: lower and fuller, still under the specials and pickups.
	"run_deck": [["run_deck_1","run_deck_2","run_deck_3","run_deck_4"], -13.0, 0.06, false],
	"run_metal": [["run_metal_1","run_metal_2","run_metal_3","run_metal_4"], -13.5, 0.06, false],
	"run_wood": [["run_wood_1","run_wood_2","run_wood_3","run_wood_4"], -12.5, 0.06, false],
	"jump": [["jump_1","jump_2"], -8.0, 0.04, false],
	"land_deck": [["land_deck_1","land_deck_2"], -8.0, 0.05, false],
	"land_metal": [["land_metal_1","land_metal_2"], -8.0, 0.05, false],
	"land_wood": [["land_wood_1","land_wood_2"], -8.0, 0.05, false],
	"skid": [["skid"], -13.0, 0.06, false],
	# What each pig does with Space
	"kick": [["kick"], -9.0, 0.05, false],
	"smash": [["smash"], -3.0, 0.03, false],
	"link": [["link"], -7.0, 0.0, true],
	"redirect": [["redirect"], -7.0, 0.04, false],
	"pulse": [["pulse"], -4.0, 0.03, false],
	"magpull": [["magpull"], -8.0, 0.02, false],
	"dive": [["dive"], -8.0, 0.04, false],
	"rewind": [["rewind"], -9.0, 0.03, false],
	# The ball
	"ball_hit": [["ball_hit"], -4.0, 0.04, false],
	"ball_bounce": [["ball_bounce_1","ball_bounce_2","ball_bounce_3"], -8.0, 0.06, false],
	"ball_reset": [["ball_reset"], -10.0, 0.0, false],
	# Rewards and progress
	"pickup": [["pickup"], -6.0, 0.0, true],
	"bonus": [["bonus"], -4.0, 0.0, true],
	"checkpoint": [["checkpoint"], -7.0, 0.0, true],
	"ready": [["ready"], -3.0, 0.0, true],
	"lever": [["lever"], -6.0, 0.0, true],
	"plate": [["plate"], -4.0, 0.0, true],
	"relay": [["relay"], -5.0, 0.0, true],
	"go": [["go"], -5.0, 0.0, true],
	"clear": [["clear"], -2.0, 0.0, true],
	# Trouble
	"hit": [["hit"], -4.0, 0.03, false],
	"zap": [["zap"], -6.0, 0.03, false],
	"fall": [["fall"], -6.0, 0.02, false],
	"respawn": [["respawn"], -10.0, 0.0, true],
	"warning": [["warning"], -8.0, 0.0, false],
	# Power Plant
	"generator": [["generator"], -5.0, 0.0, true],
	"gate": [["gate"], -7.0, 0.0, false],
	"lift_stop": [["lift_stop"], -11.0, 0.04, false],
	"grid_on": [["grid_on"], -10.0, 0.03, false],
	# Service Alley
	"shutters": [["shutters"], -2.0, 0.02, false],
	"bridge": [["bridge"], -6.0, 0.0, false],
	"steam_warn": [["steam_warn"], -13.0, 0.0, false],
	"steam": [["steam"], -10.0, 0.02, false],
	"bot_beep": [["bot_beep"], -14.0, 0.0, true],
	# Morning Rush
	"magnet": [["magnet"], -9.0, 0.0, false],
	"tram_bell": [["tram_bell"], -6.0, 0.0, true],
	"tram_clack": [["tram_clack_1","tram_clack_2"], -14.0, 0.05, false],
	"tram_dock": [["tram_dock"], -7.0, 0.0, false],
	"crossing": [["crossing"], -13.0, 0.0, true],
	"spring": [["spring"], -4.0, 0.03, false],
	"crate": [["crate"], -5.0, 0.06, false],
	"swoosh": [["swoosh"], -9.0, 0.05, false],
	"birds": [["birds"], -14.0, 0.08, false],
	"tick": [["tick"], -17.0, 0.0, false],
	"tock": [["tock"], -17.0, 0.0, false],
	# Festival Square
	"drum_push": [["drum_push"], -6.0, 0.04, false],
	"drum_1": [["drum_1"], -3.0, 0.0, true],
	"drum_2": [["drum_2"], -3.0, 0.0, true],
	"drum_3": [["drum_3"], -1.0, 0.0, true],
	"barricade": [["barricade"], -5.0, 0.0, false],
	"honk": [["honk"], -12.0, 0.03, false],
	# When pigs fly
	"wings": [["wings"], -3.0, 0.0, true],
	"flap": [["flap_1","flap_2","flap_3"], -8.0, 0.06, false],
	"wings_low": [["wings_low"], -6.0, 0.0, true],
	"wings_out": [["wings_out"], -4.0, 0.0, true],
	# Menus
	"ui_move": [["ui_move"], -17.0, 0.0, false],
	"ui_press": [["ui_press"], -11.0, 0.0, false],
	"ui_open": [["ui_open"], -12.0, 0.0, false],
	"ui_close": [["ui_close"], -12.0, 0.0, false],
	"ui_launch": [["ui_launch"], -9.0, 0.0, false],
	# Loops. Their players fade with distance from the pig.
	"loop_generator": [["loop_generator"], -20.0, 0.0, false],
	"loop_lift": [["loop_lift"], -18.0, 0.0, false],
	"loop_grid": [["loop_grid"], -18.0, 0.0, false],
	"loop_drone": [["loop_drone"], -20.0, 0.0, false],
	"loop_bot": [["loop_bot"], -21.0, 0.0, false],
	"loop_float": [["loop_float"], -19.0, 0.0, true],
	"loop_tram": [["loop_tram"], -16.0, 0.0, false],
	"loop_beam": [["loop_beam"], -19.0, 0.0, false],
	"loop_slide": [["loop_slide"], -12.0, 0.0, false],
	"loop_roll": [["loop_roll"], -19.0, 0.0, false],
	"air_plant": [["air_plant"], -23.0, 0.0, false],
	"air_alley": [["air_alley"], -22.0, 0.0, false],
	"air_rush": [["air_rush"], -23.0, 0.0, false],
	"air_festival": [["air_festival"], -23.0, 0.0, false],
}
# Pig voices, 1 to 8: a is hello, b an effort on some jumps, ow a hit, yay a clear.
const VOICES := {"a": -9.0, "b": -16.0, "ow": -8.0, "yay": -7.0}
const ABILITIES := ["kick","smash","link","redirect","pulse","magpull","dive","rewind"]
const BUS := &"Effects"
const GAINS := [-80.0,-9.0,0.0]
static var streams := {}
static var volume := 2
# Browsers hold all sound until the first tap or key. Anything asked for before
# that would pile up and go off at once, so single sounds wait for it.
static var awake := not OS.has_feature("web")
# Tests read what was asked for, since a headless run has no players.
static var tracing := false
static var trace: Array = []

static func silent() -> bool:
	return DisplayServer.get_name() == "headless"

static func prepare():
	if silent() or not streams.is_empty(): return
	if AudioServer.get_bus_index(BUS) < 0:
		var slot := AudioServer.bus_count
		AudioServer.add_bus(slot)
		AudioServer.set_bus_name(slot,BUS)
		AudioServer.set_bus_send(slot,&"Master")
		# Browsers play samples straight through, so this safety net is for the apps.
		if not OS.has_feature("web"):
			var net := AudioEffectHardLimiter.new()
			net.ceiling_db = -3.0
			AudioServer.add_bus_effect(slot,net)
	for key in TABLE:
		for file in TABLE[key][0]: fetch(file)
	for i in range(8):
		for mood in VOICES: fetch("pig%d_%s" % [i+1,mood])
	set_volume(volume)

static func fetch(file: String) -> AudioStream:
	if not streams.has(file):
		var path := DIR+file+".wav"
		var stream: AudioStream = load(path) if imported(path) else AudioStreamWAV.load_from_file(path)
		if stream is AudioStreamWAV and (file.begins_with("loop_") or file.begins_with("air_")):
			stream.loop_end = roundi(stream.get_length()*stream.mix_rate)
			stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		streams[file] = stream
	return streams[file]

# The .command launchers import only on the very first run. After a pull brings new
# sounds, they haven't been imported yet, so read those files as they are.
static func imported(path: String) -> bool:
	if not OS.has_feature("editor"): return true
	var info := ConfigFile.new()
	return info.load(path+".import") == OK and FileAccess.file_exists(info.get_value("remap","path",""))

static func set_volume(step: int):
	volume = clampi(step,0,2)
	var slot := AudioServer.get_bus_index(BUS)
	if slot < 0: return
	AudioServer.set_bus_volume_db(slot,GAINS[volume])
	AudioServer.set_bus_mute(slot,volume==0)

static func note(key: String, at := 0.0):
	if tracing: trace.append([key,at])
