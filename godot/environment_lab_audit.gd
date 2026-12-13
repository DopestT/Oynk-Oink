extends SceneTree
func _initialize():
	call_deferred("audit")
func audit():
	var p = load("res://environment_lab.tscn").instantiate()
	root.add_child(p)
	p.set_process(false)
	await physics_frame
	await physics_frame
	p.hero.position = Vector3(0,0,7)
	p.touch_dir = Vector2(0,1)
	for i in range(60):
		p._process(1.0/60)
	var blocked = p.hero.position.z < 8.8
	print("CLOSED z=",p.hero.position.z," blocked=",blocked)
	p.practice_ball.position = Vector3(0,0.5,6)
	for i in range(110):
		await physics_frame
	for i in range(60):
		p._process(1.0/60)
	var passed = p.hero.position.z > 9.5
	print("OPEN z=",p.hero.position.z," passed=",passed)
	quit(0 if blocked and passed else 1)
