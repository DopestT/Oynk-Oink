extends SceneTree
func _initialize():
	call_deferred("audit")
func audit():
	var p = load("res://character_playground.tscn").instantiate()
	root.add_child(p)
	p.set_process(false)
	p.select_hero(3)
	p.hero.position = Vector3.ZERO
	var failures = 0
	for angle in [0.0, PI/2, PI]:
		p.hero.rotation.y = angle
		p.practice_ball.position = Vector3(0,0.5,1.5)
		p.practice_ball.linear_velocity = Vector3.ZERO
		p.practice_ball.sleeping = false
		p.play_action()
		await physics_frame
		await physics_frame
		var v = p.practice_ball.linear_velocity
		var expected = Vector3(sin(angle),0,cos(angle))
		var passed = v.dot(expected) > 4.0
		print("Penny angle=",angle," velocity=",v," passed=",passed)
		if not passed: failures += 1
	print("FAILURES=",failures)
	quit(1 if failures else 0)
