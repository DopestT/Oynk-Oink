extends SceneTree
func _initialize():
 call_deferred("audit")
func audit():
 var p = load("res://environment_lab.tscn").instantiate()
 root.add_child(p)
 p.set_process(false)
 await physics_frame
 p.hero.position = Vector3(4,0,-5)
 for i in range(30): p._process(1.0/60)
 var carried = absf(p.hero.position.x-5.0)<0.03
 p.request_jump()
 var x = p.hero.position.x
 for i in range(15): p._process(1.0/60)
 var airborne = absf(p.hero.position.x-x)<0.01
 p.hero.position = Vector3(0,0,0)
 p.grounded = true
 p.jump_speed = 0
 for i in range(30): p._process(1.0/60)
 var outside = absf(p.hero.position.x)<0.01
 print("CARRIED=",carried," AIRBORNE=",airborne," OUTSIDE=",outside)
 quit(0 if carried and airborne and outside else 1)
