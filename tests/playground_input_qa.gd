extends SceneTree
var failures := 0
func check(ok: bool, label: String):
	print(label, ": ", "PASS" if ok else "FAIL")
	if not ok: failures += 1
func _initialize():
	call_deferred("audit")
func audit():
	var p = load("res://character_playground.tscn").instantiate()
	root.add_child(p)
	p.set_process(false)
	check(p.touch_dir == Vector2.ZERO and not p.sprint_enabled, "Normal launch")
	for i in range(p.NAMES.size()):
		p.touch_dir = Vector2.RIGHT
		p.sprint_enabled = true
		p.sprint_button.set_pressed_no_signal(true)
		p.select_hero(i)
		var start = p.hero.position
		p._process(0.2)
		check(p.hero.position.is_equal_approx(start) and p.touch_dir == Vector2.ZERO and not p.sprint_enabled and not p.sprint_button.button_pressed, p.NAMES[i] + " held-input switch stops")
		p.touch_dir = Vector2.RIGHT
		p._process(0.2)
		check(p.hero.position.distance_to(start) > 0.5 and p.anim.current_animation == "Walk", p.NAMES[i] + " normal movement")
		p.touch_dir = Vector2.ZERO
		p.play_action()
		check(p.action_time > 0, p.NAMES[i] + " signature animation")
		await process_frame
	p.touch_dir = Vector2.LEFT
	p.sprint_enabled = true
	p.reset_ball()
	var before = p.hero.position
	p._process(0.2)
	check(p.hero.position.is_equal_approx(before) and not p.sprint_enabled, "Retry stops held input")
	p.touch_dir = Vector2.DOWN
	p.sprint_enabled = true
	p._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	p._process(0.2)
	check(p.hero.position.is_equal_approx(before) and not p.sprint_enabled, "Focus-loss stops held input")
	p.queue_free()
	await process_frame
	var fresh = load("res://character_playground.tscn").instantiate()
	root.add_child(fresh)
	fresh.set_process(false)
	check(fresh.selected == 0 and fresh.touch_dir == Vector2.ZERO and not fresh.sprint_enabled and not fresh.sprint_button.button_pressed, "Scene relaunch clean input")
	fresh.queue_free()
	await process_frame
	print("FAILURES=",failures)
	quit(1 if failures else 0)
