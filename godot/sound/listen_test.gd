extends "res://three/route.gd"
# Plays all four levels with inputs only and checks what was heard, and when.
# godot --headless --fixed-fps 60 --path godot --script res://sound/listen_test.gd
const Bank = preload("res://sound/bank.gd")
var log := {}

func verify(ok: bool, message: String):
	print("PASS " if ok else "FAIL ",message)
	if not ok: failures += 1

func count(key: String) -> int:
	return Bank.trace.filter(func(e): return e[0]==key).size()

func heard(level: String, keys: Array):
	var missing := keys.filter(func(k): return count(k)==0)
	verify(missing.is_empty(),"%s: heard %d kinds of sound%s" % [level,keys.size(),"" if missing.is_empty() else ", missing "+", ".join(missing)])

func pace(level: String):
	# More than this in any one second would be a machine gun, not a footstep.
	var worst := 0
	var name := ""
	for i in range(Bank.trace.size()):
		var n := 0
		for j in range(i,Bank.trace.size()):
			if Bank.trace[j][1] >= Bank.trace[i][1] and Bank.trace[j][1]-Bank.trace[i][1] < 1.0 and Bank.trace[j][0]==Bank.trace[i][0]: n += 1
		if n > worst:
			worst = n
			name = Bank.trace[i][0]
	verify(worst <= 8,"%s: busiest single sound is %s, %d in a second" % [level,name,worst])
	var tally := {}
	for e in Bank.trace: tally[e[0]] = tally.get(e[0],0)+1
	print("  ",tally)
	Bank.trace.clear()

func every_file():
	var missing := []
	for key in Bank.TABLE:
		for file in Bank.TABLE[key][0]:
			if not load(Bank.DIR+file+".wav") is AudioStreamWAV: missing.append(file)
	for i in range(8):
		for mood in Bank.VOICES:
			if not load(Bank.DIR+"pig%d_%s.wav" % [i+1,mood]) is AudioStreamWAV: missing.append("pig%d_%s" % [i+1,mood])
	verify(missing.is_empty(),"every sound file loads "+str(missing))

func run():
	Bank.tracing = true
	every_file()
	tour = Tour.CLASSICS
	await play_plant(Tour.CLASSICS[0])
	heard("Power Plant",["go","step_deck","step_metal","jump","land_metal","pig_a","link","generator","kick","plate","relay","gate","loop_lift","lift_stop","loop_grid","grid_on","loop_generator","pickup","clear","air_plant"])
	pace("Power Plant")
	if failures==0: await go_next(2)
	if failures==0: await alley()
	heard("Service Alley",["go","smash","shutters","checkpoint","step_deck","step_metal","jump","land_deck","kick","ball_hit","lever","ball_bounce","plate","bridge","steam_warn","steam","relay","loop_bot","bot_beep","pickup","clear","air_alley"])
	pace("Service Alley")
	# The tour now runs the rebuilt Morning Rush; rebuilt_rush() below covers its sounds.
	# The first one is still in the project, so its sounds are checked here.
	if failures==0: await classic_rush()
	if failures==0: await rush()
	heard("Morning Rush",["go","magpull","magnet","loop_roll","plate","tram_bell","loop_tram","tram_clack","loop_beam","ready","jump","land_metal","relay","tram_dock","checkpoint","tick","tock","pickup","clear","air_rush"])
	pace("Morning Rush")
	if failures==0: await go_next(4)
	if failures==0: await festival()
	heard("Festival Square",["go","pulse","drum_push","loop_slide","drum_1","drum_2","drum_3","barricade","bridge","step_wood","jump","land_deck","relay","loop_float","honk","pickup","clear","air_festival"])
	pace("Festival Square")
	if failures==0: await trouble()
	if failures==0 and ResourceLoader.exists("res://three/rush_run.tscn"): await rebuilt_rush()
	if failures==0: await menus()
	print("LISTEN_FAILURES=",failures)
	quit(1 if failures else 0)

func trouble():
	# Every pig, a miss, a fall and the wings, on the first deck of Service Alley.
	current_scene.queue_free()
	await load_test_stage(2)
	await tap(KEY_ENTER)
	for i in range(8):
		await tap(KEY_1+i)
		await linger(0.2)
		await tap(KEY_SPACE)
		await linger(0.2)
	heard("The crew",Bank.ABILITIES+["pig_a"])
	await tap(KEY_2)
	await move_to(2,12.47)
	await tap(KEY_SPACE)
	Input.action_press("ui_up")
	await wait_for(func(): return p.damage_count==1,4.0)
	Input.action_release("ui_up")
	await linger(0.8)
	heard("Falling",["fall","respawn"])
	verify(count("hit")==0,"a fall is a whistle, not a knock")
	for key in ["wings","flap","wings_low","wings_out"]:
		p.cues.cue(key)
		await linger(0.1)
	heard("Wings",["wings","flap","wings_low","wings_out"])
	# From a standing jump, the landing is heard within two steps of touching down.
	Bank.trace.clear()
	await tap(KEY_J)
	await wait_for(func(): return not p.on_ground,0.5)
	await wait_for(func(): return p.on_ground,2.0)
	await process_frame
	await process_frame
	verify(count("jump")==1 and count("land_deck")==1,"one jump, one landing, on time")

func classic_rush():
	await tap(KEY_ENTER)
	for i in range(5): await process_frame
	p = current_scene
	change_scene_to_file(Tour.CLASSIC_RUSH)
	for i in range(8): await process_frame
	p = current_scene

func rebuilt_rush():
	# The forward-running Morning Rush, where it exists. Its own route test plays it through,
	# so this only checks the pieces that make a sound, with the pig carried to each.
	p.queue_free()
	p = load("res://three/rush_run.tscn").instantiate()
	root.add_child(p)
	current_scene = p
	for i in range(8): await process_frame
	Bank.trace.clear()
	await tap(KEY_ENTER)
	await tap(KEY_6)
	carry(p.PAD)
	await linger(0.3)
	await tap(KEY_SPACE)
	await wait_for(func(): return p.step == 1,3.0)
	await linger(0.6)
	heard("Rebuilt rush, magnet",["magpull","magnet","plate","bridge"])
	carry(Vector3(0.6,1.3,-33.0))
	await linger(6.5)
	heard("Rebuilt rush, crossing",["crossing","loop_tram"])
	carry(p.wings_pickup.position-Vector3.UP*0.9)
	await linger(0.2)
	verify(p.fly_left > 0.0,"wings on")
	for i in range(3):
		await tap(KEY_J)
		await linger(0.25)
	p.fly_left = 1.7
	await linger(2.0)
	heard("Rebuilt rush, wings",["wings","flap","wings_low","wings_out"])
	verify(count("bonus")==0 and count("wings")==1 and count("wings_out")==1,"wings have their own sounds, once each")
	carry(p.BOUNCE+Vector3.UP*1.2)
	await linger(0.6)
	heard("Rebuilt rush, awning",["spring","land_wood"])
	pace("Rebuilt rush")

func carry(at: Vector3):
	p.walker.velocity = Vector3.ZERO
	p.walker.position = at
	p.hero.position = at

func menus():
	OS.set_environment("OINK_TEST_PROFILE",OS.get_user_data_dir()+"/listen-check-"+str(OS.get_process_id())+"-")
	# Stand in for a browser, where nothing may sound before the first press.
	Bank.awake = false
	change_scene_to_file("res://showcase/terminal.tscn")
	for i in range(20): await process_frame
	Bank.trace.clear()
	current_scene.cycle(1)
	await process_frame
	await process_frame
	verify(Bank.trace.is_empty(),"silent before the first press")
	await tap(KEY_RIGHT)
	verify(Bank.awake and count("pig_a")==1,"first press wakes the sound")
	await tap(KEY_DOWN)
	await tap(KEY_SPACE)
	await process_frame
	verify(count("ui_move")==1 and count(Bank.ABILITIES[current_scene.roster])==1,"level select and ability preview")
	var app = root.get_node("Circuit")
	app.launch(2)
	for i in range(14): await process_frame
	verify(count("ui_launch")==1,"level launch")
	await tap(KEY_ENTER)
	await tap(KEY_ESCAPE)
	await process_frame
	verify(count("ui_open")==1,"pause card opens")
	app.change_effects()
	verify(app.effects==0 and Bank.volume==0 and app.stored and int(app.read_slot(app.generation%2).effects)==0,"sounds off is saved")
	app.change_effects()
	app.change_effects()
	verify(app.effects==2 and Bank.volume==2,"sounds back on")
	await tap(KEY_ESCAPE)
	await process_frame
	verify(count("ui_close")==1 and count("skid")==0,"pause card closes")
	for slot in [0,1]: DirAccess.remove_absolute(app.path+str(slot)+".json")
