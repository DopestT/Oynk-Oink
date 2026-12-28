extends SceneTree
# One continuous run. Only input events move the hero or affect the mechanism.
# godot --headless --fixed-fps 60 --script res://power_plant_route_test.gd
var p
var capture := OS.get_environment("PLANT_CAPTURE")
var failures := 0
var bonus := "--bonus" in OS.get_cmdline_user_args()
var movie := "--demo" in OS.get_cmdline_user_args()

func linger(seconds: float):
	var elapsed := 0.0
	while elapsed < seconds:
		await process_frame
		elapsed += maxf(p.get_process_delta_time(), 0.001)

func _initialize():
	call_deferred("run")

func expect(ok: bool, label: String):
	print("PASS " if ok else "FAIL ", label, "  pos=", p.hero.position, "  t=", p.format_time(p.level_time))
	if not ok:
		failures += 1

func tap(key: Key):
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.physical_keycode = key
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await process_frame

func wait_for(predicate: Callable, seconds: float):
	var elapsed := 0.0
	while not predicate.call() and elapsed < seconds:
		await process_frame
		elapsed += maxf(p.get_process_delta_time(), 0.001)
	return predicate.call()

func walk(axis: int, target: float):
	var sign_dir := signf(target - p.hero.position[axis])
	var action := (("ui_right" if sign_dir > 0 else "ui_left") if axis == 0 else ("ui_down" if sign_dir > 0 else "ui_up"))
	Input.action_press(action)
	var reached = await wait_for(func(): return sign_dir * (target - p.hero.position[axis]) < 0.045, 7.0)
	Input.action_release(action)
	await process_frame
	if not reached:
		expect(false, "walk %s to %.2f" % [action, target])

func shot(label: String):
	if capture.is_empty(): return
	await RenderingServer.frame_post_draw
	var err := root.get_texture().get_image().save_png(capture + "-" + label + ".png")
	if err != OK: failures += 1

func run():
	await play_plant("res://power_plant_run.tscn")
	await replay_plant()

func play_plant(path: String):
	if not path.is_empty():
		p = load(path).instantiate()
		root.add_child(p)
		current_scene = p
	else:
		p = current_scene
	for i in range(12): await process_frame
	await shot("intro")
	if movie: await linger(2.0)
	expect(p.level_time == 0 and p.start_card.visible, "title waits for input")
	await tap(KEY_ENTER)
	await tap(KEY_3)
	expect(p.level_started and p.selected == 2, "Glitch selected")
	await shot("spawn")
	if bonus:
		await walk(0, 8.0)
		await walk(2, 1.0)
		expect(p.respawn == Vector3(8,0,1), "save east checkpoint")
		await walk(0, 11.1)
		await walk(2, 6.5)
		await walk(0, 8.0)
		expect(p.secret_found and p.damage_count == 0, "recover fuse beyond patrol")
		await shot("fuse")
		await walk(0, 3.0)
		await walk(2, 3.9)
	else:
		await walk(0, 3.0)
		await walk(2, 2.1)
	await tap(KEY_SPACE)
	expect(p.powered, "generator on")
	await tap(KEY_1)
	await walk(2, 0.8)
	await walk(0, 0)
	await shot("kick")
	await tap(KEY_SPACE)
	expect(await wait_for(func(): return p.circuit_latched, 3), "one kick latches plate")
	# The bonus run uses the on-screen sprint toggle to catch the first lift.
	if bonus: p.sprint_button.button_pressed = true
	await walk(0, -7.0)
	await walk(2, -3.45)
	if bonus: p.sprint_button.button_pressed = false
	await wait_for(func(): return fmod(p.elevator_clock, 8.0) >= 7.05 or fmod(p.elevator_clock, 8.0) < 1.0, 8.1)
	await tap(KEY_J)
	await walk(2, -5.0)
	expect(await wait_for(func(): return p.elevator_riding, 1.2), "land on lift")
	expect(await wait_for(func(): return p.upper_relay, 5.0), "ride to relay")
	await shot("relay")
	await walk(0, 0.0)
	await walk(2, 6.0)
	await shot("exit")
	# Walk until the player actually crosses the finish trigger. A fixed tolerance
	# can release Down just short of the gate on frames that end at z = 9.49.
	Input.action_press("ui_down")
	await wait_for(func(): return p.level_finished, 2.0)
	Input.action_release("ui_down")
	await process_frame
	expect(p.level_finished and p.finish_card.visible and p.damage_count == 0, "clean finish")
	var final_time: float = p.level_time
	for i in range(10): await process_frame
	expect(p.level_time == final_time, "finish freezes timer")
	await shot("finish")
	if movie: await linger(2.0)

func replay_plant():
	await tap(KEY_ENTER)
	await process_frame
	p = current_scene
	expect(p.start_card.visible and not p.level_started and not p.powered and not p.circuit_latched and not p.upper_relay and p.energy_tokens == 10 and not p.secret_found, "replay resets level")
	print("ROUTE_FAILURES=", failures)
	quit(1 if failures else 0)
