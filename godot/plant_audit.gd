extends SceneTree
func _initialize():
 call_deferred("audit")
func audit():
 var p = load("res://environment_lab.tscn").instantiate()
 root.add_child(p)
 p.set_process(false)
 p.set_physics_process(false)
 await physics_frame
 p.pad_active = true
 p.update_plant()
 var locked = not p.gate_unlocked() and not p.circuit_latched
 p.powered = true
 p.pad_active = false
 p.update_plant()
 var ordered = not p.gate_unlocked()
 p.pad_active = true
 p.update_plant()
 p.pad_active = false
 p.update_plant()
 var latched = p.circuit_latched and not p.gate_unlocked()
 p.hero.position = Vector3(-7,2.2,-5)
 p.elevator_riding = true
 p.update_plant()
 var unlocked = p.gate_unlocked()
 p.hero.position = Vector3(0,0,10)
 p.update_plant()
 var complete = p.plant_complete
 p.powered = false
 p.update_plant()
 var reset = not p.gate_unlocked()
 print("LOCKED=",locked," ORDERED=",ordered," LATCHED=",latched," UNLOCKED=",unlocked," COMPLETE=",complete," RESET=",reset)
 quit(0 if locked and ordered and latched and unlocked and complete and reset else 1)
