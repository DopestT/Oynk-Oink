extends "res://power_plant_route_test.gd"
const Tour = preload("res://three/tour.gd")
# Which four levels this run plays: the rebuilt tour, or with --classic the first versions.
var tour: Array = Tour.SCENES

func go_next(number: int):
	await tap(KEY_ENTER)
	for i in range(5): await process_frame
	p = current_scene
	expect(p != null and p.scene_file_path == tour[number-1] and not p.level_started, "arrive on level %d" % number)

func move_to(axis: int, goal: float):
	if absf(p.hero.position[axis]-goal) > 0.052: await walk(axis,goal)

func load_test_stage(number: int):
	p = load(tour[number-1]).instantiate()
	root.add_child(p)
	current_scene = p
	for i in range(8): await process_frame

func leap_to(z: float):
	Input.action_press("ui_up")
	await tap(KEY_J)
	await wait_for(func(): return p.hero.position.z <= z,1.5)
	Input.action_release("ui_up")
	await linger(0.22)

func alley():
	await shot("alley-title")
	if movie: await linger(1.6)
	await tap(KEY_ENTER)
	await tap(KEY_2)
	await move_to(2,12.47)
	await tap(KEY_SPACE)
	expect(p.step == 1, "shutters smashed")
	await move_to(2,8.33)
	await leap_to(6.11)
	expect(p.hero.position.z<6.6 and p.on_ground, "first crossing")
	await move_to(0,-2.45)
	await move_to(2,3.65)
	await tap(KEY_1)
	await shot("bank")
	if movie: await linger(0.45)
	await tap(KEY_SPACE)
	expect(await wait_for(func(): return p.step==2,3.0), "two levers and the bank")
	if failures>0: return
	await move_to(0,-3.0)
	await move_to(2,-3.31)
	await wait_for(func(): return p.steam_clock < 1.12,3.8)
	await shot("bridge")
	await move_to(2,-7.66)
	await leap_to(-9.82)
	expect(p.step==3 and p.on_ground,"bridge to courier checkpoint")
	await move_to(2,-10.36)
	await leap_to(-12.59)
	if bonus:
		await move_to(0,0.84)
		expect(p.secret_found,"alley fuse")
		await move_to(0,-3.0)
	await move_to(2,-14.42)
	Input.action_press("ui_up")
	await wait_for(func(): return p.level_finished,1.0)
	Input.action_release("ui_up")
	expect(p.level_finished and p.damage_count==0, "alley cleared")
	await shot("alley-finish")
	if movie: await linger(1.5)

func rush():
	await shot("rush-title")
	if movie: await linger(1.6)
	await tap(KEY_ENTER)
	await tap(KEY_6)
	await move_to(0,3.76)
	await move_to(2,10.1)
	await shot("magnet")
	if movie: await linger(0.5)
	await tap(KEY_SPACE)
	expect(await wait_for(func(): return p.step == 1, 2.4),"counterweight docked")
	if failures: return
	await move_to(0,2.0)
	await move_to(2,5.15)
	expect(p.riding and p.step==2,"tram boarded")
	if not p.riding: return
	await wait_for(func(): return p.hero.position.z-p.BEAM < 0.99,4)
	await tap(KEY_J)
	await linger(0.24)
	await shot("tram")
	expect(await wait_for(func(): return p.docked and p.cleared_beam,4.2),"jumped the beam and docked")
	if failures: return
	await move_to(2,-7.14)
	expect(p.step==3,"station checkpoint")
	if bonus:
		await move_to(0,4.3)
		await move_to(2,-9.08)
		expect(p.secret_found,"morning fuse")
	await move_to(0,-2.55)
	await move_to(2,-9.75)
	await leap_to(-12.0)
	expect(p.hero.position.z < -11.45 and p.on_ground, "final gap")
	await shot("clock")
	Input.action_press("ui_up")
	await wait_for(func(): return p.level_finished,2.0)
	Input.action_release("ui_up")
	expect(p.level_finished and p.damage_count==0,"Morning Rush cleared")
	await shot("trilogy-finish")
	if movie: await linger(0.8)

func festival():
	await shot("festival-title")
	if movie: await linger(1.6)
	await tap(KEY_ENTER)
	expect(p.level_started,"festival started")
	await tap(KEY_5)
	expect(p.selected==4,"Snort selected")
	await move_to(2,11.5)
	await tap(KEY_SPACE)
	expect(await wait_for(func(): return p.step==1,2.0),"drum line docked")
	if failures: return
	await move_to(2,8.33)
	await leap_to(6.11)
	expect(p.hero.position.z<6.6 and p.on_ground,"festival first crossing")
	await move_to(0,2.5)
	await move_to(2,4.4)
	await shot("big-drum")
	await tap(KEY_SPACE)
	expect(await wait_for(func(): return p.step==2,2.0),"big drum docked")
	if failures: return
	await move_to(0,-3.0)
	await move_to(2,-7.66)
	await leap_to(-9.82)
	expect(p.step==3 and p.on_ground,"stage checkpoint")
	if failures: return
	await move_to(2,-10.36)
	await leap_to(-12.59)
	if bonus:
		await move_to(0,0.84)
		expect(p.secret_found,"festival fuse")
		await move_to(0,-3.0)
	await move_to(2,-14.42)
	Input.action_press("ui_up")
	await wait_for(func(): return p.level_finished,1.5)
	Input.action_release("ui_up")
	expect(p.level_finished and p.damage_count==0,"Festival Square cleared")
	await shot("tour-finish")
	if movie: await linger(2.15)

func rush_run():
	# The rebuilt Morning Rush, level 3 of the tour.
	await shot("rush-title")
	await tap(KEY_ENTER)
	expect(p.level_started, "run started")
	expect(p.selected == 5, "Truffle leads")
	await move_to(2, 4.5)
	await leap_to(1.0)
	expect(p.on_ground and p.hero.position.z < 1.7, "first gap")
	await move_to(2, -2.4)
	await move_to(0, 1.6)
	await move_to(2, -12.9)
	expect(p.hero.position.y > 1.1, "ramp up to the plaza")
	await move_to(0, -1.6)
	await move_to(2, -19.6)
	await tap(KEY_SPACE)
	expect(await wait_for(func(): return p.step == 1, 3.0), "weight on its cradle")
	if failures: return
	await move_to(0, 0.6)
	await move_to(2, -33.4)
	expect(p.hero.position.y > 1.1, "over the drawbridge")
	await wait_for(func(): var t: float = fmod(p.tram_clock, 6.4); return t > 4.3 and t < 4.6, 7.0)
	await move_to(2, -40.0)
	expect(p.damage_count == 0, "beat the tram")
	await move_to(2, -50.0)
	expect(p.step == 2, "past the crossing")
	if bonus:
		await move_to(2, -52.6)
		await move_to(0, -1.4)
		expect(p.fly_left > 0, "wings on")
		await fly_to_billboard()
	else:
		await move_to(2, -58.3)
		Input.action_press("ui_up")
		await tap(KEY_J)
		var up: bool = await wait_for(func(): return p.step == 3, 3.0)
		Input.action_release("ui_up")
		expect(up, "awning bounce to the roofs")
	if failures: return
	await move_to(0, 0.6)
	await move_to(2, -68.6)
	await wait_for(func(): var ph: float = fmod(1.5*p.tram_clock, PI); return ph > 0.95 and ph < 1.2, 5.0)
	await move_to(2, -72.0)
	expect(p.damage_count == 0, "past the swinging sign")
	await move_to(2, -74.6)
	await leap_to(-77.9)
	expect(p.on_ground and p.hero.position.y > 3.0, "roof gap")
	await move_to(2, -95.0)
	Input.action_press("ui_up")
	await wait_for(func(): return p.level_finished, 3.0)
	Input.action_release("ui_up")
	expect(p.level_finished and p.damage_count == 0, "clock tower reached")
	if bonus: expect(p.secret_found, "fuse from the billboard roof")

func fly_to_billboard():
	# Flap up and to the left until standing on the billboard roof.
	Input.action_press("ui_up")
	Input.action_press("ui_left")
	await tap(KEY_J)
	for i in range(24):
		await linger(0.2)
		if p.hero.position.y < 7.6: await tap(KEY_J)
		if p.hero.position.x < -4.6:
			Input.action_release("ui_left")
		if p.hero.position.z < -64.6:
			Input.action_release("ui_up")
		if p.on_ground and p.hero.position.y > 6.0: break
	Input.action_release("ui_up")
	Input.action_release("ui_left")
	expect(await wait_for(func(): return p.on_ground and p.hero.position.y > 6.0, 2.0), "landed on the billboard roof")
	if failures: return
	await move_to(2, -67.6)
	await move_to(0, -5.6)
	expect(p.secret_found, "fuse")
	# Hop off the right side onto the roof below.
	await move_to(0, 0.6)
	expect(await wait_for(func(): return p.step == 3, 3.0), "down on the roofs")

func load_scene(path: String):
	p = load(path).instantiate()
	root.add_child(p)
	current_scene = p
	for i in range(8): await process_frame

# Wings flight for the rebuilt levels: flap toward (x, z) until standing
# on a roof higher than floor_y.
func fly_to(x: float, z: float, floor_y: float, top_y: float):
	Input.action_press("ui_up")
	var side := "ui_left" if x < p.hero.position.x else "ui_right"
	Input.action_press(side)
	await tap(KEY_J)
	for i in range(30):
		await linger(0.2)
		if p.hero.position.y < top_y: await tap(KEY_J)
		if absf(p.hero.position.x - x) < 0.5: Input.action_release(side)
		if p.hero.position.z < z: Input.action_release("ui_up")
		if p.on_ground and p.hero.position.y > floor_y: break
	Input.action_release("ui_up")
	Input.action_release(side)
	expect(await wait_for(func(): return p.on_ground and p.hero.position.y > floor_y, 2.0), "landed on the billboard roof")

func plant_run():
	# The rebuilt Power Plant, level 1 of the tour.
	await shot("plant-run-title")
	await tap(KEY_ENTER)
	expect(p.level_started, "plant run started")
	expect(p.selected == 2, "Glitch leads")
	await move_to(2, 4.6)
	await leap_to(1.0)
	expect(p.on_ground and p.hero.position.z < 1.8 and p.hero.position.y > -0.2, "first gap")
	await move_to(0, 0.6)
	await move_to(2, -14.0)
	expect(p.hero.position.y > 1.3, "ramp up to the generator deck")
	await move_to(0, -1.9)
	await move_to(2, -16.8)
	await tap(KEY_SPACE)
	expect(await wait_for(func(): return p.step == 1, 3.0), "generator restarted")
	if failures: return
	await linger(0.8)
	await move_to(0, 0.6)
	await move_to(2, -30.6)
	expect(p.hero.position.y > 1.3, "over the new bridge")
	await tap(KEY_1)
	await linger(0.3)
	await tap(KEY_SPACE)
	expect(await wait_for(func(): return p.step == 2, 3.0), "core in its socket")
	if failures: return
	await linger(0.6)
	await move_to(2, -46.6)
	await wait_for(func(): var t: float = fmod(p.spark_clock, 3.6); return t > 3.5 or t < 0.1, 5.0)
	await move_to(2, -53.0)
	expect(p.damage_count == 0, "crossed the spark floor")
	if bonus:
		await move_to(2, -63.0)
		await move_to(0, -1.6)
		expect(p.fly_left > 0, "wings on")
		await fly_to(-3.6, -77.4, 6.0, 7.8)
		if failures: return
		await move_to(2, -80.0)
		await move_to(0, -4.0)
		expect(p.secret_found, "fuse")
		await move_to(2, -81.6)
		await move_to(0, 0.6)
		expect(await wait_for(func(): return p.step == 3, 3.0), "down on the high catwalk")
	else:
		await move_to(2, -67.0)
		Input.action_press("ui_up")
		await tap(KEY_J)
		var up: bool = await wait_for(func(): return p.step == 3, 3.0)
		Input.action_release("ui_up")
		expect(up, "spring to the high catwalk")
	if failures: return
	await move_to(0, 0.6)
	if p.hero.position.z > -77.0:
		await move_to(2, -76.6)
		# Go just as the drone swings out to one end of its track.
		await wait_for(func(): var a: float = fmod(1.6*p.clock, TAU); return a > 0.75 and a < 0.95, 5.0)
		await move_to(2, -81.5)
		expect(p.damage_count == 0, "past the drone")
	await move_to(2, -85.6)
	await leap_to(-88.9)
	expect(p.on_ground and p.hero.position.y > 3.0, "catwalk gap")
	await move_to(2, -103.0)
	Input.action_press("ui_up")
	await wait_for(func(): return p.level_finished, 3.0)
	Input.action_release("ui_up")
	expect(p.level_finished and p.damage_count == 0, "exit yard reached")
	if bonus: expect(p.secret_found, "fuse from the billboard gantry")

func alley_run():
	# The rebuilt Service Alley, level 2 of the tour.
	await shot("alley-run-title")
	await tap(KEY_ENTER)
	expect(p.level_started, "alley run started")
	expect(p.selected == 1, "Porkchop leads")
	await move_to(2, 4.6)
	await leap_to(1.0)
	expect(p.on_ground and p.hero.position.z < 1.8 and p.hero.position.y > -0.2, "first gap")
	await move_to(0, 0.0)
	await move_to(2, -10.6)
	await tap(KEY_SPACE)
	expect(await wait_for(func(): return p.step == 1, 3.0), "shutters smashed")
	if failures: return
	await move_to(2, -18.0)
	await move_to(0, 0.6)
	await move_to(2, -29.6)
	expect(p.hero.position.y > 1.2, "up the fire escape")
	await wait_for(func(): var t: float = fmod(p.steam_clock, 4.2); return t > 4.05 or t < 0.1, 6.0)
	await move_to(2, -43.0)
	expect(p.damage_count == 0, "crossed the steam bridge")
	expect(await wait_for(func(): return p.step == 2, 2.0), "over the vents")
	if failures: return
	await move_to(2, -56.4)
	await wait_for(func(): var a: float = fmod(1.35*p.clock, TAU); return a > 0.8 and a < 1.0, 6.0)
	await move_to(2, -62.6)
	expect(p.damage_count == 0, "dodged the courier")
	if bonus:
		await move_to(2, -64.6)
		await move_to(0, -1.6)
		expect(p.fly_left > 0, "wings on")
		await fly_to(-3.6, -77.4, 6.0, 7.8)
		if failures: return
		await move_to(2, -80.0)
		await move_to(0, -4.0)
		expect(p.secret_found, "fuse")
		await move_to(2, -81.6)
		await move_to(0, 0.6)
		expect(await wait_for(func(): return p.step == 3, 3.0), "down on the rooftops")
	else:
		await move_to(0, 0.6)
		await move_to(2, -67.8)
		Input.action_press("ui_up")
		await tap(KEY_J)
		var up: bool = await wait_for(func(): return p.step == 3, 3.0)
		Input.action_release("ui_up")
		expect(up, "awning bounce to the rooftops")
	if failures: return
	await move_to(0, 0.6)
	await move_to(2, -85.6)
	await leap_to(-88.9)
	expect(p.on_ground and p.hero.position.y > 3.0, "rooftop gap")
	await move_to(2, -103.0)
	Input.action_press("ui_up")
	await wait_for(func(): return p.level_finished, 3.0)
	Input.action_release("ui_up")
	expect(p.level_finished and p.damage_count == 0, "exit gate reached")
	if bonus: expect(p.secret_found, "fuse from the neon billboard")

func festival_run():
	# The rebuilt Festival Square, level 4 of the tour.
	await shot("festival-run-title")
	await tap(KEY_ENTER)
	expect(p.level_started, "festival run started")
	expect(p.selected == 4, "Snort leads")
	await move_to(2, 4.6)
	await leap_to(1.0)
	expect(p.on_ground and p.hero.position.z < 1.8 and p.hero.position.y > -0.2, "first gap")
	await move_to(0, 0.3)
	await move_to(2, -6.2)
	await tap(KEY_SPACE)
	expect(await wait_for(func(): return p.step == 1, 3.0), "drums on their pads")
	expect(p.docked.count(true) == 2, "both drums docked")
	if failures: return
	await linger(0.6)
	await move_to(0, 0.6)
	await move_to(2, -22.6)
	Input.action_press("ui_up")
	await tap(KEY_J)
	var up: bool = await wait_for(func(): return p.step == 2, 3.0)
	Input.action_release("ui_up")
	expect(up, "bass drum bounce onto the stage")
	if failures: return
	await move_to(2, -53.6)
	await wait_for(func(): var t: float = fmod(p.clock, 6.4); return t > 3.3 and t < 3.5, 8.0)
	await move_to(2, -61.0)
	expect(p.damage_count == 0, "let the parade pass")
	if bonus:
		await move_to(2, -64.6)
		await move_to(0, -1.6)
		expect(p.fly_left > 0, "wings on")
		await fly_to(-3.6, -77.4, 6.0, 7.8)
		if failures: return
		await move_to(2, -80.0)
		await move_to(0, -4.0)
		expect(p.secret_found, "fuse")
		await move_to(2, -81.6)
		await move_to(0, 0.6)
		expect(await wait_for(func(): return p.step == 3, 3.0), "down on the balconies")
	else:
		await move_to(0, 0.6)
		await move_to(2, -67.8)
		Input.action_press("ui_up")
		await tap(KEY_J)
		var up2: bool = await wait_for(func(): return p.step == 3, 3.0)
		Input.action_release("ui_up")
		expect(up2, "drum bounce to the balconies")
	if failures: return
	await move_to(0, 0.6)
	await move_to(2, -85.6)
	await leap_to(-88.9)
	expect(p.on_ground and p.hero.position.y > 3.0, "balcony gap")
	await move_to(2, -103.0)
	Input.action_press("ui_up")
	await wait_for(func(): return p.level_finished, 3.0)
	Input.action_release("ui_up")
	expect(p.level_finished and p.damage_count == 0, "festival gate reached")
	if bonus: expect(p.secret_found, "fuse from the festival billboard")

func run():
	var args := OS.get_cmdline_user_args()
	if "--classic" in args or "--classic-alley" in args or "--classic-festival" in args or "--classic-rush" in args:
		await run_classic(args)
		return
	# The rebuilt tour: all four levels, or one with --plant, --alley, --rush or --festival.
	var full := not ("--plant" in args or "--alley" in args or "--rush" in args or "--festival" in args)
	var first := 1
	if "--alley" in args: first = 2
	elif "--rush" in args: first = 3
	elif "--festival" in args: first = 4
	await load_test_stage(first)
	var plays := [plant_run, alley_run, rush_run, festival_run]
	for n in range(first, 5):
		if failures: break
		await plays[n-1].call()
		if not full: break
		if failures == 0 and n < 4: await go_next(n+1)
	if failures==0:
		var results: Dictionary = get_meta(Tour.KEY,{})
		expect(results.has(first) and (not full or results.size()==4 and p.finish_text.text.contains("ALL FOUR")), "correct summary")
		if bonus and full: expect(p.finish_text.text.contains("4 / 4 fuses"),"all fuses")
		print("RESULTS=",results)
		if full:
			await go_next(1)
			expect(not has_meta(Tour.KEY), "fresh tour clears only session totals")
	print("TOUR_FAILURES=",failures)
	quit(1 if failures else 0)

# The first versions of the four levels, as they were before the rebuild.
func run_classic(args: Array):
	tour = Tour.CLASSICS
	var full := "--classic" in args
	if full:
		await play_plant(tour[0])
		if failures==0: await go_next(2)
	elif "--classic-festival" in args: await load_test_stage(4)
	elif "--classic-rush" in args: await load_test_stage(3)
	else: await load_test_stage(2)
	if failures==0 and p.scene_file_path==tour[1]:
		await alley()
		if failures==0: await go_next(3)
	if failures==0 and p.scene_file_path==tour[2]:
		await rush()
		if failures==0 and full: await go_next(4)
		elif not full:
			print("TOUR_FAILURES=",failures)
			quit(1 if failures else 0)
			return
	if failures==0: await festival()
	if failures==0:
		var results: Dictionary = get_meta(Tour.KEY,{})
		expect(results.has(4) and (not full or results.size()==4 and p.finish_text.text.contains("ALL FOUR")), "correct summary")
		if bonus and full: expect(p.finish_text.text.contains("4 / 4 fuses"),"all fuses")
		print("RESULTS=",results)
		if full:
			await go_next(1)
			expect(not has_meta(Tour.KEY), "fresh classic tour clears only session totals")
	print("TOUR_FAILURES=",failures)
	quit(1 if failures else 0)
