extends SceneTree
# Verify collision in the actual three-stage lab interlock, including partial power.
func _initialize():
	call_deferred("audit")

func audit():
	var p = load("res://environment_lab.tscn").instantiate()
	root.add_child(p)
	p.set_process(false)
	await physics_frame
	await physics_frame
	p.hero.position = Vector3(0,0,7)
	p.touch_dir = Vector2(0,1)
	for i in range(60):
		p._process(1.0/60)
	var blocked = p.hero.position.z < 8.8 and not p.gate_unlocked()
	print("CLOSED z=",p.hero.position.z," blocked=",blocked)
	p.practice_ball.position = Vector3(0,0.5,6)
	for i in range(110):
		await physics_frame
	for i in range(60):
		p._process(1.0/60)
	var plate_only = p.pad_active and not p.circuit_latched and not p.gate_unlocked() and p.hero.position.z < 8.8
	p.select_hero(2)
	p.hero.position = p.terminal.position + Vector3(0,-0.6,-1)
	p.play_action()
	p.update_plant()
	var needs_lift = p.powered and p.circuit_latched and not p.gate_unlocked()
	p.hero.position = Vector3(-7,0.6,-5)
	p.walker.position = p.hero.position
	p.elevator_clock = 0
	for i in range(300):
		await physics_frame
		p._process(1.0/60)
	var relay = p.upper_relay and p.gate_unlocked() and p.puzzle_gate.position.y > 3.4
	p.hero.position = Vector3(0,0,7)
	p.walker.position = p.hero.position
	p.elevator_riding = false
	p.touch_dir = Vector2(0,1)
	for i in range(60):
		p._process(1.0/60)
	var passed = p.hero.position.z > 9.5 and p.plant_complete
	print("PLATE_ONLY_LOCKED=",plate_only," NEEDS_LIFT=",needs_lift," RELAY=",relay," OPEN z=",p.hero.position.z," passed=",passed)
	quit(0 if blocked and plate_only and needs_lift and relay and passed else 1)
