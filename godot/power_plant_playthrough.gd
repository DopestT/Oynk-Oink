extends SceneTree
# Plays the Power Plant level in real time (physics on) with scripted inputs.
var p
func _initialize():
	call_deferred("run")
func wait(sec: float):
	var t = 0.0
	while t < sec:
		await process_frame
		t += 1.0/60.0
func put(at: Vector3):
	p.hero.position = at
	p.walker.position = at
func run():
	p = load("res://power_plant_run.tscn").instantiate()
	root.add_child(p)
	await wait(0.5)
	var frozen = p.level_time == 0.0
	p.begin_level()
	p.select_hero(2)
	put(Vector3(4,0,3))
	await wait(0.2)
	p.play_action()
	var powered = p.powered
	p.select_hero(0)
	put(Vector3(0,0,1.2))
	await wait(0.3)
	p.play_action()
	await wait(3.0)
	var latched = p.circuit_latched
	var kicks = 1
	while not p.circuit_latched and kicks < 6:
		p.reset_ball()
		put(Vector3(0,0,1.2))
		p.practice_ball.position = Vector3(0,0.5,2.2)
		await wait(1.0)
		p.play_action()
		kicks += 1
		await wait(3.0)
	latched = p.circuit_latched
	p.elevator_clock = 0.0
	put(Vector3(-7,0.6,-5))
	await wait(4.0)
	var relay = p.upper_relay
	put(Vector3(0,0,6.5))
	await wait(1.5)
	Input.action_press("ui_down")
	await wait(2.5)
	Input.action_release("ui_down")
	await wait(0.2)
	print("FROZEN=",frozen," POWERED=",powered," LATCHED=",latched," KICKS=",kicks," RELAY=",relay," HERO=",p.hero.position," DONE=",p.level_finished," TIME=",p.format_time(p.level_time))
	print(p.finish_text.text.replace("\n"," / "))
	quit(0 if frozen and powered and latched and relay and p.level_finished else 1)
