extends Node
# Plays the sounds in bank.gd from a small pool, so they overlap instead of cutting each other off.
const Bank = preload("res://sound/bank.gd")
const FLAT := 14
const PLACED := 8
# The same sound twice within this many seconds is one sound.
const GAP := 0.035
var flat: Array[AudioStreamPlayer] = []
var placed: Array[AudioStreamPlayer3D] = []
var loops := {}
var recent := {}
var previous := {}
var semitones := 0.0
var now := 0.0
# Its own dice, so sound never changes the game's random numbers.
var dice := RandomNumberGenerator.new()

func _ready():
	if Bank.silent(): return
	Bank.prepare()
	for i in range(FLAT):
		var p := AudioStreamPlayer.new()
		p.bus = Bank.BUS
		add_child(p)
		flat.append(p)
	for i in range(PLACED): placed.append(spot())

func spot() -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.bus = Bank.BUS
	# Only left and right come from the scene. Loudness follows the pig, not the camera.
	p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
	p.attenuation_filter_cutoff_hz = 20500.0
	p.panning_strength = 0.7
	p.max_db = 6.0
	add_child(p)
	return p

func pitch_of(steps: float) -> float: return pow(2.0,steps/12.0)

func play(key: String, db := 0.0, steps := 0.0, where = null, from := 0.0) -> bool:
	if not Bank.TABLE.has(key): return false
	var entry: Array = Bank.TABLE[key]
	var files: Array = entry[0]
	var pick := 0
	if files.size() > 1:
		# Never the same take twice running.
		pick = dice.randi_range(0,files.size()-2)
		if pick >= previous.get(key,files.size()): pick += 1
		previous[key] = pick
	var pitch := pitch_of(steps+(semitones if entry[3] else 0.0))*(1.0+dice.randf_range(-entry[2],entry[2]))
	return send(key,files[pick],entry[1]+db,pitch,where,from)

func voice(pig: int, mood: String, db := 0.0) -> bool:
	return send("pig_"+mood,"pig%d_%s" % [pig+1,mood],Bank.VOICES[mood]+db,1.0+dice.randf_range(-0.04,0.04),null,0.0)

func send(key: String, file: String, db: float, pitch: float, where, from: float) -> bool:
	if not Bank.awake or db < -50.0: return false
	if now-recent.get(key,-1.0) < GAP: return false
	recent[key] = now
	Bank.note(key,now)
	if flat.is_empty() or Bank.fetch(file) == null: return true
	var pool: Array = flat if where == null else placed
	var chosen = pool[0]
	for p in pool:
		if not p.playing:
			chosen = p
			break
		# All busy: the one closest to its end gives way.
		if left_in(p) < left_in(chosen): chosen = p
	chosen.stream = Bank.fetch(file)
	chosen.pitch_scale = pitch
	# Equal-power panning takes 3 dB off a sound straight ahead. Give it back.
	chosen.volume_db = db if where == null else db+3.0
	if where != null: chosen.position = where
	chosen.play(from)
	return true

func left_in(p) -> float:
	return p.stream.get_length()-p.get_playback_position() if p.playing and p.stream else 0.0

# Call every tick with how loud a loop should be now. -80 lets it fade out and stop.
func hold(key: String, db: float, dt: float, where = null, pitch := 1.0):
	var target := db+float(Bank.TABLE[key][1]) if db > -60.0 else -80.0
	if not loops.has(key):
		if target < -60.0: return
		var fresh = null
		if not Bank.silent():
			fresh = spot() if where != null else AudioStreamPlayer.new()
			if where == null:
				fresh.bus = Bank.BUS
				add_child(fresh)
			fresh.stream = Bank.fetch(Bank.TABLE[key][0][0])
		loops[key] = [fresh,-80.0]
	var entry: Array = loops[key]
	var before: float = entry[1]
	# Quick to arrive, a little slower to leave. From silence, start at the edge of hearing.
	if target > -60.0: entry[1] = move_toward(maxf(before,-48.0),target,dt*150.0)
	else: entry[1] = move_toward(before,-80.0,dt*110.0)
	var sounding: bool = entry[1] > -60.0
	if sounding and before <= -60.0: Bank.note(key,now)
	var p = entry[0]
	if p == null: return
	if where != null: p.position = where
	p.volume_db = entry[1]+(3.0 if where != null else 0.0)
	p.pitch_scale = pitch*pitch_of(semitones if Bank.TABLE[key][3] else 0.0)
	if sounding and not p.playing: p.play()
	elif not sounding and p.playing: p.stop()

func hush(dt: float):
	for key in loops: hold(key,-80.0,dt)

func _exit_tree():
	for p in flat+placed: p.stop()
	for key in loops:
		if loops[key][0]: loops[key][0].stop()
