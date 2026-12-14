extends SceneTree
func _initialize():
	call_deferred("audit")
func audit():
	var p = load("res://environment_lab.tscn").instantiate()
	root.add_child(p)
	p.set_process(false)
	await physics_frame
	await physics_frame
	p.hero.position = Vector3(-3,0,2)
	p.touch_dir = Vector2(0,1)
	for i in range(30): p._process(1.0/60)
	var blocked = p.hero.position.z < 2.8
	p.request_jump()
	for i in range(30): p._process(1.0/60)
	p.touch_dir = Vector2.ZERO
	for i in range(40): p._process(1.0/60)
	var landed = p.grounded and absf(p.hero.position.y-0.5)<0.05
	print("BLOCKED=",blocked," PLATFORM=",landed," POS=",p.hero.position)
	quit(0 if blocked and landed else 1)
