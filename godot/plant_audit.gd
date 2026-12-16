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
 var locked = not p.gate_unlocked() and not p.circuit_latched and p.exit_indicator.material_override.albedo_color.is_equal_approx(Color("a33b42"))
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
 var unlocked = p.gate_unlocked() and p.exit_indicator.material_override.albedo_color.is_equal_approx(Color("45d477"))
 p.hero.position = Vector3(0,0,10)
 p.update_plant()
 var complete = p.plant_complete
 p.powered = false
 p.update_plant()
 var reset = not p.gate_unlocked() and not p.plant_complete and not p.circuit_latched and not p.upper_relay
 var prompt_reset = p.status.text.ends_with("Glitch: restore power")
 p.powered = true
 p.update_plant()
 var retry = not p.plant_complete and not p.gate_unlocked() and p.exit_indicator.material_override.albedo_color.is_equal_approx(Color("a33b42"))
 print("LOCKED=",locked," ORDERED=",ordered," LATCHED=",latched," UNLOCKED=",unlocked," COMPLETE=",complete," RESET=",reset," PROMPT=",prompt_reset," RETRY=",retry)
 quit(0 if locked and ordered and latched and unlocked and complete and reset and prompt_reset and retry else 1)
