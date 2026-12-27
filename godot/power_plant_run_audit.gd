extends SceneTree
# Headless check that the Power Plant level can be finished start to end.
func _initialize():
	call_deferred("audit")
func audit():
	var p = load("res://power_plant_run.tscn").instantiate()
	root.add_child(p)
	p.set_process(false)
	p.set_physics_process(false)
	await physics_frame
	await physics_frame
	var waits = p.start_card.visible and not p.level_started
	p.begin_level()
	var started = p.level_started and not p.start_card.visible
	p.walker.position = Vector3(-10,0,8)
	var sealed_left = p.walker.test_move(p.walker.global_transform, Vector3(0,0,3))
	p.walker.position = Vector3(10,0,8)
	var sealed_right = p.walker.test_move(p.walker.global_transform, Vector3(0,0,3))
	p.walker.position = Vector3(0,0,0)
	p.select_hero(2)
	p.hero.position = p.terminal.position + Vector3(1,-0.6,0)
	p.play_action()
	var powered = p.powered and p.energy_tokens == 5
	var hint_ball = p.current_objective().contains("Oynk")
	p.select_hero(0)
	p.practice_ball.freeze = true
	p.practice_ball.position = Vector3(0,0.4,6)
	p._physics_process(0.016)
	p.update_plant()
	var latched = p.circuit_latched
	p.hero.position = Vector3(-7,2.2,-5)
	p.elevator_riding = true
	p.update_plant()
	var relay = p.upper_relay and p.gate_unlocked()
	p.elevator_riding = false
	p.hero.position = Vector3(0,0,10)
	p.walker.position = p.hero.position
	p._process(0.016)
	var finished = p.level_finished and p.finish_card.visible and p.finish_text.text.contains("COMPLETE")
	print("WAITS=",waits," STARTED=",started," SEALED=",sealed_left and sealed_right," POWERED=",powered," HINT=",hint_ball," LATCHED=",latched," RELAY=",relay," FINISHED=",finished)
	quit(0 if waits and started and sealed_left and sealed_right and powered and hint_ball and latched and relay and finished else 1)
