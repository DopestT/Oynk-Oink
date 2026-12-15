extends SceneTree
func _initialize():
 call_deferred("audit")
func audit():
 var p = load("res://environment_lab.tscn").instantiate()
 root.add_child(p)
 p.set_process(false)
 await physics_frame
 p.hero.position = p.elevator.position + Vector3(0,0.7,0)
 for i in range(35):
  p._process(1.0/60)
  await physics_frame
 var boarded = p.elevator_riding
 var start = p.hero.position.y
 for i in range(120):
  p._process(1.0/60)
  await physics_frame
 var raised = p.hero.position.y > start+0.5 and absf(p.hero.position.y-p.elevator.position.y-0.2)<0.12
 p.request_jump()
 p._process(1.0/60)
 var exit_ok = not p.elevator_riding and p.jump_speed>0
 print("BOARD=",boarded," RAISED=",raised," JUMP=",exit_ok)
 quit(0 if boarded and raised and exit_ok else 1)
