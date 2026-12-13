extends SceneTree
func _initialize():
	call_deferred("audit")
func audit():
	var p = load("res://character_playground.tscn").instantiate()
	root.add_child(p)
	var failures = 0
	for i in [0,1]:
		p.select_hero(i)
		p.hero.position = Vector3.ZERO
		p.practice_ball.position = Vector3(0,0.5,2)
		p.practice_ball.linear_velocity = Vector3.ZERO
		p.play_action()
		await physics_frame
		await physics_frame
		var speed = p.practice_ball.linear_velocity.length()
		print(p.NAMES[i], " ball speed=",speed)
		if speed < 2: failures += 1
	print("FAILURES=",failures)
	quit(1 if failures else 0)
