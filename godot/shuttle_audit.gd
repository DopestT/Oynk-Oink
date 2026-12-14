extends SceneTree
func _initialize():
	call_deferred("audit")
func audit():
	var p = load("res://environment_lab.tscn").instantiate()
	root.add_child(p)
	p.set_process(false)
	await physics_frame
	p.hero.position = p.shuttle.position + Vector3(0,0.8,0)
	for i in range(35):
		p._process(1.0/60)
		await physics_frame
	var boarded = p.riding
	var start = p.hero.position.x
	var relative = start-p.shuttle.position.x
	for i in range(30):
		p._process(1.0/60)
		await physics_frame
	var carried = absf(p.hero.position.x-start)>0.2 and absf(p.hero.position.x-p.shuttle.position.x-relative)<0.15
	p.request_jump()
	p._process(1.0/60)
	var dismount = not p.riding and p.jump_speed>0
	print("BOARD=",boarded," RIDE=",carried," JUMP=",dismount)
	quit(0 if boarded and carried and dismount else 1)
