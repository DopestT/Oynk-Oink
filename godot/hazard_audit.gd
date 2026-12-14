extends SceneTree
func _initialize():
	call_deferred("audit")
func audit():
	var p = load("res://environment_lab.tscn").instantiate()
	root.add_child(p)
	p.set_process(false)
	p.set_physics_process(false)
	await physics_frame
	p.hero.position = Vector3(8,0,1)
	p.check_hazard()
	var saved = p.respawn == Vector3(8,0,1)
	p.hero.position = Vector3(8,0,4)
	p.hazard_clock = 1.0
	p.check_hazard()
	var safe = p.damage_count == 0
	p.hazard_clock = 3.0
	p.hero.position.y = 0.8
	p.check_hazard()
	var airborne = p.damage_count == 0
	p.hero.position.y = 0
	p.check_hazard()
	var recovered = p.damage_count == 1 and p.hero.position == p.respawn and p.grounded
	p.check_hazard()
	var no_repeat = p.damage_count == 1
	print("CHECKPOINT=",saved," SAFE=",safe," AIRBORNE=",airborne," RECOVERY=",recovered," NO_REPEAT=",no_repeat)
	quit(0 if saved and safe and airborne and recovered and no_repeat else 1)
