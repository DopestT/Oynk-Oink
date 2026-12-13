extends SceneTree
func _initialize():
	call_deferred("audit")
func audit():
	var p = load("res://character_playground.tscn").instantiate()
	root.add_child(p)
	p.set_process(false)
	p.select_hero(5)
	p.hero.position = Vector3.ZERO
	var failures = 0
	for distance in [3.0, 9.0]:
		p.practice_ball.position = Vector3(0,0.5,distance)
		p.practice_ball.linear_velocity = Vector3.ZERO
		p.practice_ball.sleeping = false
		p.play_action()
		await physics_frame
		await physics_frame
		var z = p.practice_ball.linear_velocity.z
		var passed = z < -1.0 if distance < 8.0 else absf(z) < 0.1
		print("Truffle distance=",distance," velocity_z=",z," passed=",passed)
		if not passed: failures += 1
	print("FAILURES=",failures)
	quit(1 if failures else 0)
