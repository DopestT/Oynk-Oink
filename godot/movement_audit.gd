extends SceneTree
func _initialize():
	call_deferred("audit")
func audit():
	var p = load("res://character_playground.tscn").instantiate()
	root.add_child(p)
	p.set_process(false)
	var failures = 0
	for i in range(p.NAMES.size()):
		p.select_hero(i)
		var start = p.hero.position
		p.touch_dir = Vector2(1,0)
		p._process(0.2)
		var moved = p.hero.position.distance_to(start) > 0.5
		var walk = p.anim != null and p.anim.current_animation == "Walk"
		var turn = absf(p.hero.rotation.y - PI/2) < 0.01
		p.touch_dir = Vector2.ZERO
		p._process(0.2)
		var idle = p.anim != null and p.anim.current_animation == "Idle"
		p.play_action()
		var action = p.action_time > 0
		print(p.NAMES[i], " move=",moved," walk=",walk," turn=",turn," idle=",idle," action=",action," clips=",p.anim.get_animation_list() if p.anim else [])
		if not (moved and walk and turn and idle and action): failures += 1
		await process_frame
	print("FAILURES=",failures)
	quit(1 if failures else 0)
