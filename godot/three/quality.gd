extends "res://three/route.gd"
# The things a clean playthrough never does: jump through the exit, hop round
# the shutters, keep a key held through a fall, switch pigs at full speed,
# stand under the lift. Only key and touch events move the pig; a few checks
# start it close to the spot to stay short.
const Pad = preload("res://showcase/touch_pad.gd")

func press(k: Key, down: bool):
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

# These checks were written for the first versions of the levels (and the
# rebuilt Morning Rush). The rebuilt tour gets its own checks below.
const OLD := ["res://three/plant.tscn","res://three/alley.tscn","res://three/rush_run.tscn","res://three/festival.tscn"]

func start(n: int):
	await start_at(OLD[n-1])

func start_at(path: String):
	change_scene_to_file(path)
	for i in range(8): await process_frame
	p = current_scene
	await tap(KEY_ENTER)

func put(at: Vector3):
	p.hero.position = at
	p.walker.position = at
	await linger(0.1)

func exit_jump(n, ahead: float):
	if n is String: await start_at(n)
	else: await start(n)
	p.step = 3
	var gate: Vector3 = p.city.exit_point
	await put(gate+Vector3(0,0.02,3.9))
	press(KEY_SHIFT,true)
	press(KEY_UP,true)
	await wait_for(func(): return p.hero.position.z < gate.z+ahead,2.0)
	press(KEY_J,true)
	await wait_for(func(): return p.level_finished or p.damage_count > 0,2.5)
	for k in [KEY_J,KEY_UP,KEY_SHIFT]: press(k,false)
	expect(p.level_finished and p.damage_count == 0,"%s: a sprint jump through the gate finishes" % p.title)
	var clock: float = p.level_time
	await linger(0.8)
	expect(p.on_ground and p.level_time == clock and p.anim.current_animation == "Idle","lands behind the finish card, clock stopped")

func hop_round(n: int):
	await start(n)
	var wall: float = p.barricade.position.z
	await put(Vector3(2.93,0.02,wall+0.75))
	for k in [KEY_SHIFT,KEY_RIGHT,KEY_J]: press(k,true)
	await wait_for(func(): return p.hero.position.x > 3.72,0.5)
	press(KEY_RIGHT,false)
	press(KEY_UP,true)
	await wait_for(func(): return p.hero.position.z < wall-0.6 or p.damage_count > 0,1.2)
	for k in [KEY_SHIFT,KEY_UP,KEY_J]: press(k,false)
	expect((p.hero.position.z > wall or p.hero.position.y < -1.0) and p.step == 0,"%s: no way round the end of the barrier" % p.title)

func fall_and_switch():
	await start(2)
	press(KEY_DOWN,true)
	await linger(0.35)
	var speed: float = p.move_velocity.length()
	await tap(KEY_3)
	expect(p.selected == 2 and p.move_velocity.length() > speed-0.1,"switching pigs keeps the run going")
	press(KEY_DOWN,false)
	p.barricade.collision_layer = 0
	p.step = 1
	p.save_at(Vector3(0,0,9.58))
	await put(Vector3(0,0.02,9.6))
	press(KEY_UP,true)
	await wait_for(func(): return p.damage_count == 1,3.0)
	p.hud.selectors[6].pressed.emit()
	expect(p.selected == 6 and not p.hero.visible,"a pig picked while respawning stays hidden")
	await linger(0.8)
	expect(p.hero.visible and p.damage_count == 1 and absf(p.hero.position.z-9.58) < 0.05,"a key held through a fall does not walk off again")
	press(KEY_UP,false)
	await linger(0.1)
	press(KEY_UP,true)
	await linger(0.15)
	expect(p.hero.position.z < 9.4,"a fresh press moves at once")
	press(KEY_UP,false)

func jump_top(how: String) -> float:
	if how == "touch": finger(true)
	else: press(KEY_J,true)
	var top := 0.0
	var clock := 0.0
	while clock < 1.0:
		await process_frame
		if how == "tap": press(KEY_J,false)
		clock += maxf(p.get_process_delta_time(),0.001)
		top = maxf(top,p.hero.position.y)
	if how == "touch": finger(false)
	else: press(KEY_J,false)
	return top

func finger(down: bool):
	var e := InputEventScreenTouch.new()
	e.index = 1
	e.position = Pad.JUMP
	e.pressed = down
	root.push_input(e,true)

func touch_float():
	for n in [1,2]:
		await start(n)
		await tap(KEY_T)
		var tapped: float = await jump_top("tap")
		var by_key: float = await jump_top("key")
		var by_touch: float = await jump_top("touch")
		expect(by_key > tapped+0.015 and absf(by_key-by_touch) < 0.01,"level %d: holding the touch button floats like holding J" % n)
		expect(not p.jump_held,"letting go ends the float")

# Walk with a key held and return how close the pig came to a prop.
func pass_by(prop: Node3D, k: Key, seconds: float) -> float:
	press(k,true)
	var closest := 9.0
	var clock := 0.0
	while clock < seconds:
		await process_frame
		clock += maxf(p.get_process_delta_time(),0.001)
		closest = minf(closest,(p.hero.position-prop.position).slide(Vector3.UP).length())
	press(k,false)
	return closest

func solid_props():
	await start(1)
	var closest: float = await pass_by(p.practice_ball,KEY_DOWN,1.0)
	expect(closest > 0.6 and p.hero.position.z > 2.6,"walks round the ball, not through it")
	await start(4)
	expect(not p.practice_ball.visible,"no unused ball in Festival Square")
	await put(Vector3(2.5,0.02,4.9))
	closest = await pass_by(p.drums[2],KEY_UP,1.4)
	expect(closest > 0.9 and p.hero.position.z < 2.0 and p.damage_count == 0,"walks round the big drum")

func lift_and_hit():
	await start(1)
	p.powered = true
	p.circuit_latched = true
	await wait_for(func(): return p.elevator.position.y > 1.98,9.0)
	await put(Vector3(-7,0,-5))
	await linger(5.0)
	expect(p.lift_waiting and p.elevator.position.y > 1.6 and p.current_objective().contains("Step out"),"the lift waits above a pig")
	await walk(2,-3.4)
	expect(await wait_for(func(): return p.elevator.position.y < 0.25,9.0),"and comes down beside one")
	await put(Vector3(8,0,1))
	await put(Vector3(8,0,2.7))
	await wait_for(func(): return p.hazard_active(),4.5)
	var view: float = p.camera.position.z
	press(KEY_DOWN,true)
	await wait_for(func(): return p.damage_count == 1,1.5)
	await linger(0.1)
	expect(not p.hero.visible and p.camera.position.z > view-0.5,"a hit shows where it happened first")
	await linger(0.5)
	expect(p.hero.visible and p.hero.position.is_equal_approx(p.respawn),"then the pig is back and waits for a fresh press")
	press(KEY_DOWN,false)

func hints_fit():
	for n in [2,3,4,5,6,7]:
		if n > 4: await start_at(Tour.SCENES[[0,1,3][n-5]])
		else: await start(n)
		for s in range(4):
			p.step = s
			for who in range(8):
				p.selected = who
				p.hud.update_display()
				var right: float = p.objective_label.position.x+p.objective_label.get_minimum_size().x
				if right > p.hud.task.size.x: expect(false,"hint fits its panel: "+p.objective_label.text)
	expect(Tour.hits(1) == "1 hit" and Tour.hits(0) == "0 hits","counts read right")

func run():
	await load_test_stage(2)
	for n in [2,3,4,Tour.SCENES[0],Tour.SCENES[1],Tour.SCENES[3]]:
		await exit_jump(n,3.6)
		await exit_jump(n,2.4)
	await hop_round(2)
	await hop_round(4)
	await fall_and_switch()
	await touch_float()
	await solid_props()
	await lift_and_hit()
	await hints_fit()
	print("QUALITY_FAILURES=",failures)
	quit(1 if failures else 0)
