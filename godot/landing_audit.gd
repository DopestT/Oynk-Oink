extends SceneTree
func _initialize():
	call_deferred("audit")
func audit():
	var p = load("res://environment_lab.tscn").instantiate()
	root.add_child(p)
	p.set_process(false)
	await physics_frame
	var ok = true
	for c in range(8):
		p.select_hero(c)
		p.request_jump()
		var before = p.landing_count
		var compressed = false
		var balanced = false
		for i in range(65):
			p._process(1.0/60)
			compressed = compressed or p.hero.scale.y < 0.99
			balanced = balanced or p.landing_balance > 0.02
		var passed = balanced and p.landing_balance < 0.0001 and compressed and p.landing_count == before + 1 and p.hero.scale.is_equal_approx(Vector3.ONE) and p.grounded
		print("CHARACTER=",c," LANDING=",passed)
		ok = ok and passed
	quit(0 if ok else 1)
