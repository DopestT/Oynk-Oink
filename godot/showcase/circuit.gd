extends CanvasLayer
# Persistent UI and records for this campaign only. Other scenes and test
# harnesses run independently until the player opens the terminal.
const D = preload("res://showcase/design.gd")
const Tour = preload("res://three/tour.gd")
const HOME := "res://showcase/terminal.tscn"
var active := false
var ending := false
var busy := false
var generation := 0
var path := "user://circuit"
var stored := true
var best := [0,0,0,0]
var fuses := 0
var clean := 0
var volume := 2
var place := 0
var total := 0
var music: AudioStreamPlayer
var pause_key: Button
var overlay: Panel
var music_button: Button
var screen_button: Button
var fade: Panel
var dissolve: Tween
var saved_label: Label
var hud_prompt: Label
const Sounds = preload("res://sound/bank.gd")
var effects := 2
var effects_button: Button
var last_tune := -1
var last_gain := 100.0

func boot():
	if active: return
	active = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 32
	get_tree().scene_changed.connect(arrived)
	if OS.has_feature("editor") and not OS.get_environment("OINK_TEST_PROFILE").is_empty():
		path = OS.get_environment("OINK_TEST_PROFILE")
	load_records()
	Sounds.set_volume(effects)
	Sounds.prepare()
	music = AudioStreamPlayer.new()
	add_child(music)
	get_window().min_size = Vector2i(800,500)
	pause_key = D.button(self,Rect2(974,84,132,42),"Esc   Menu",pause_toggle)
	pause_key.hide()
	hud_prompt = D.label(self,Vector2(0,0),"",16,D.SEA)
	hud_prompt.hide()
	overlay = D.panel(self,Rect2(0,0,1280,800),Color("07091ac7"),0)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.hide()
	var card := D.panel(overlay,Rect2(332,86,616,628),D.NIGHT,28)
	D.label(card,Vector2(40,31),"O Y N K O P O L I S     /     P I T   S T O P",15,D.PETAL)
	D.label(card,Vector2(38,59),"Paused",46,D.PAPER,1.4)
	D.label(card,Vector2(40,138),"Arrows    Move         Shift    Sprint         J    Jump\nSpace    Ability         1–8    Switch          B    Reset ball\nR    Restart          T    Touch pad          F    Full screen",18,D.LILAC,0.28).add_theme_constant_override("line_spacing",9)
	var resume_button := D.button(card,Rect2(40,265,536,59),"Resume      /      Return",pause_toggle,D.SEA,21)
	resume_button.name = "Resume"
	D.button(card,Rect2(40,338,261,54),"Restart level",retry)
	D.button(card,Rect2(315,338,261,54),"Level select",home)
	music_button = D.button(card,Rect2(40,405,169,54),"Music",change_volume)
	effects_button = D.button(card,Rect2(223,405,170,54),"Sounds",change_effects)
	screen_button = D.button(card,Rect2(407,405,169,54),"Full screen",fullscreen)
	D.button(card,Rect2(40,472,536,51),"Quit game",close_game,Color("37243f"))
	saved_label = D.label(card,Vector2(42,553),"",16,D.LILAC,0.35)
	fade = D.panel(self,Rect2(0,0,1280,800),D.NIGHT,0)
	fade.hide()
	add_child(preload("res://sound/menu_sound.gd").new())

func valid(data: Variant) -> bool:
	if not data is Dictionary or data.get("format") != 1: return false
	for k in ["revision","fuses","clean","volume"]:
		if not (data.get(k) is float or data.get(k) is int): return false
		if data[k]<0 or data[k]!=floor(data[k]): return false
	var top := (1<<Tour.SCENES.size())-1
	# Saves from before the sound effects have no setting for them, and that is fine.
	var heard = data.get("effects",2)
	if not (heard is float or heard is int) or heard<0 or heard>2 or heard!=floor(heard): return false
	if data.volume>2 or data.clean>top or data.fuses>top: return false
	# Saves from the three-level build stay valid; the new level starts unplayed.
	if not data.get("best") is Array or data.best.size()<3 or data.best.size()>Tour.SCENES.size(): return false
	for t in data.best:
		if not (t is int or t is float) or t<0 or t>86400000 or floor(t)!=t: return false
	return true

func read_slot(slot: int) -> Dictionary:
	var file := path+str(slot)+".json"
	if FileAccess.file_exists(file):
		var json := JSON.new()
		if json.parse(FileAccess.get_file_as_string(file))==OK and valid(json.data):
			return json.data
	return {}

func load_records():
	for slot in [0,1]:
		var data := read_slot(slot)
		if data.is_empty() or int(data.revision)<=generation: continue
		generation = int(data.revision)
		for i in range(best.size()): best[i] = int(data.best[i]) if i<data.best.size() else 0
		clean = int(data.clean)
		fuses = int(data.fuses)
		volume = int(data.volume)
		effects = int(data.get("effects",2))

func save_records():
	# Alternate slots. The previous verified generation survives a torn write.
	var next := generation+1
	var file := FileAccess.open(path+str(next%2)+".json",FileAccess.WRITE)
	stored = false
	if file:
		file.store_string(JSON.stringify({"format":1,"revision":next,"best":best,"fuses":fuses,"clean":clean,"volume":volume,"effects":effects}))
		file.close()
		var saved := read_slot(next%2)
		stored = saved.get("revision")==next and saved.best.map(func(n): return int(n))==best and saved.get("fuses")==fuses and saved.get("clean")==clean and saved.get("volume")==volume and saved.get("effects")==effects
	if stored: generation = next

func next_level() -> int:
	for i in range(best.size()):
		if best[i]==0: return i+1
	return 1

func clear_count() -> int:
	return best.size()-best.count(0)

func medal_count() -> int:
	return best.size()*3

func earned() -> int:
	var count := 0
	for i in range(best.size()):
		count += ((clean>>i)&1)+((fuses>>i)&1)
	return count+clear_count()

func finish(game, number: int, scores: Dictionary):
	var i := number-1
	var stamp := maxi(1,roundi(game.level_time*100))
	var record: bool = best[i]==0 or stamp<int(best[i])
	if record: best[i] = stamp
	if game.secret_found: fuses |= 1<<i
	if game.damage_count==0: clean |= 1<<i
	save_records()
	total = 0
	if scores.size()==best.size():
		for entry in scores.values(): total += roundi(entry[0]*100)
	if number==best.size():
		var button: Button = game.finish_card.find_children("*","Button",true,false)[0]
		button.text = "CITY LIGHTS     /     RETURN" if clear_count()==best.size() else "LEVEL SELECT     /     RETURN"
	hud_prompt.text = ("PERSONAL BEST" if record else "BEST   "+D.time(best[i]))+"     /     "+("%d OF %d MEDALS" % [earned(),medal_count()]) if stored else "SAVE UNAVAILABLE    /    SESSION ONLY"
	hud_prompt.add_theme_stylebox_override("normal",D.box(D.NIGHT,12))
	hud_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud_prompt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hud_prompt.position = Vector2(61,664)
	hud_prompt.size = Vector2(470,52)
	hud_prompt.show()

func arrived():
	var current := get_tree().current_scene
	if not current: return
	place = Tour.SCENES.find(current.scene_file_path)+1
	busy = false
	# A web page has nothing to quit to. The button would only freeze the game.
	if OS.has_feature("web"):
		for item in overlay.get_child(0).get_children():
			if item is Button and item.text=="Quit game": item.hide()
	pause_key.visible = place>0
	hud_prompt.hide()
	if place>0:
		get_window().title = "OINKOYNK   /   0%d    %s" % [place,D.TITLES[place-1]]
	if dissolve: dissolve.kill()
	fade.show()
	fade.modulate.a = 0.92
	dissolve = create_tween()
	dissolve.tween_property(fade,"modulate:a",0.0,0.28)
	dissolve.tween_callback(fade.hide)
	# Tracks: 0 menu, 1-3 the first three levels, 4 the finale. Festival reuses 2.
	tune(4 if ending else (2 if place==4 else place))

func tune(index: int):
	var song := "res://showcase/track%d.wav" % index
	if last_tune==index or DisplayServer.get_name()=="headless" or not ResourceLoader.exists(song): return
	last_tune = index
	music.stream = load(song)
	if music.stream is AudioStreamWAV:
		var wav := music.stream as AudioStreamWAV
		wav.loop_end = roundi(wav.get_length() * wav.mix_rate)
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	music.volume_db = -60
	music.play()
	gain()

func gain():
	last_gain = [-80.0,-22.0,-13.0][volume]
	if overlay.visible: last_gain -= 9.0
	if volume==0 and music: music.volume_db = -80.0

func _process(dt):
	if not active or not music or not music.playing: return
	music.volume_db = move_toward(music.volume_db,last_gain,dt*64.0)

func music_text() -> String:
	return "Music    "+["Off","Low","On"][volume]

func change_volume():
	volume = (volume+1)%3
	save_records()
	gain()
	update_buttons()

func change_effects():
	effects = (effects+1)%3
	Sounds.set_volume(effects)
	save_records()
	update_buttons()

func update_buttons():
	music_button.text = music_text()
	effects_button.text = "Sounds    "+["Off","Low","On"][effects]
	screen_button.text = "Windowed" if get_window().mode in [Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN] else "Full screen"
	saved_label.text = "Records save after each clear. Leaving ends this attempt." if stored else "Could not save. Your records are only in memory."

func fullscreen():
	if DisplayServer.get_name()=="headless": return
	var win := get_window()
	win.mode = Window.MODE_WINDOWED if win.mode in [Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN] else Window.MODE_FULLSCREEN
	update_buttons()

func pause_toggle():
	if not active or busy or place==0: return
	var level := get_tree().current_scene
	if not level: return
	level.reset_movement_input()
	overlay.visible = not overlay.visible
	get_tree().paused = overlay.visible
	update_buttons()
	gain()

func load_scene(scene: String):
	if busy: return
	busy = true
	overlay.hide()
	get_tree().paused = false
	gain()
	if get_tree().change_scene_to_file(scene)!=OK:
		busy = false
		push_error("Cannot open "+scene)

func launch(number: int):
	ending = false
	if get_tree().has_meta(Tour.KEY): get_tree().remove_meta(Tour.KEY)
	load_scene(Tour.SCENES[number-1])

func home(celebrate:=false):
	ending = celebrate and clear_count()==best.size()
	if get_tree().has_meta(Tour.KEY): get_tree().remove_meta(Tour.KEY)
	load_scene(HOME)

func retry():
	if place>0: load_scene(Tour.SCENES[place-1])

func _exit_tree():
	if is_instance_valid(music): music.stop()

func close_game():
	if is_instance_valid(music): music.stop()
	get_tree().quit()

func _input(event):
	if not active or busy or not (event is InputEventKey and event.pressed and not event.echo): return
	match event.keycode:
		KEY_ESCAPE:
			if place==0: return
			pause_toggle()
		KEY_F: fullscreen()
		KEY_ENTER, KEY_KP_ENTER:
			if not overlay.visible: return
			pause_toggle()
		_:
			if not overlay.visible: return
	get_viewport().set_input_as_handled()

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and active and place>0 and not busy and not overlay.visible:
		var level = get_tree().current_scene
		if level and level.get("level_started") and not level.get("level_finished"):
			pause_toggle()
