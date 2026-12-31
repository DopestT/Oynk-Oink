extends "res://three/route.gd"
# Plays the rebuilt Morning Rush start to finish through game inputs only.
# With --bonus it also takes the wings up to the billboard roof and the fuse.

func run():
	p = load("res://three/rush_run.tscn").instantiate()
	root.add_child(p)
	current_scene = p
	for i in range(8): await process_frame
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
	if failures: return finish()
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
	if failures: return finish()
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
	finish()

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

func finish():
	print("FINISH=", p.finish_text.text.replace("\n"," | ") if p.level_finished else "not finished")
	print("RUN_FAILURES=", failures)
	quit(1 if failures else 0)
