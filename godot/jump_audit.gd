extends SceneTree
func _initialize():
	call_deferred("audit")
func audit():
	var p = load("res://environment_lab.tscn").instantiate()
	root.add_child(p)
	p.set_process(false)
	await physics_frame
	p.request_jump()
	var peak = 0.0
	for i in range(65):
		p._process(1.0/60)
		peak = maxf(peak,p.hero.position.y)
		if i == 10:
			var before = p.jump_speed
			p.request_jump()
			if p.jump_speed != before: quit(1); return
	var landed = p.grounded and absf(p.hero.position.y)<0.01
	print("PEAK=",peak," LANDED=",landed)
	quit(0 if peak>0.8 and landed else 1)
