extends SceneTree
func _initialize():
	call_deferred("audit")
func audit():
	var p = load("res://environment_lab.tscn").instantiate()
	root.add_child(p)
	p.set_process(false)
	p.select_hero(0)
	p.hero.position = Vector3(3,0,3)
	p.play_action()
	var wrong = not p.powered
	p.select_hero(2)
	p.hero.position = Vector3.ZERO
	p.play_action()
	var far = not p.powered
	p.hero.position = Vector3(3,0,3)
	p.play_action()
	var on = p.powered
	var angle = p.rotor.rotation.y
	for i in range(20): await physics_frame
	var motion = absf(p.rotor.rotation.y-angle)>0.1
	p.play_action()
	var off = not p.powered
	print("WRONG HERO=",wrong," RANGE=",far," ON=",on," MOTION=",motion," OFF=",off)
	quit(0 if wrong and far and on and motion and off else 1)
