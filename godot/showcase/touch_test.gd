extends "res://three/route.gd"
const Pad = preload("res://showcase/touch_pad.gd")

func contact(index: int, point: Vector2, press: bool, canceled:=false):
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = point
	e.pressed = press
	e.canceled = canceled
	root.push_input(e,true)

func drag(index: int, point: Vector2):
	var e := InputEventScreenDrag.new()
	e.index = index
	e.position = point
	root.push_input(e,true)

func frames(n: int):
	for i in range(n): await process_frame

func run():
	OS.set_environment("OINK_TEST_PROFILE",OS.get_user_data_dir()+"/touch-check-"+str(OS.get_process_id())+"-")
	change_scene_to_file("res://showcase/terminal.tscn")
	await frames(18)
	var app = root.get_node("Circuit")
	for n in range(1,Tour.SCENES.size()+1):
		app.launch(n)
		await frames(14)
		p = current_scene
		await tap(KEY_ENTER)
		await frames(9)
		if not p.hud.pad.visible: await tap(KEY_T)
		expect(p.hud.pad.is_visible_in_tree(),"thumb controls visible")
		var start: Vector3 = p.hero.position
		contact(2,Pad.BASE,true)
		drag(2,Pad.BASE+Vector2.RIGHT*61)
		await frames(8)
		expect(p.hero.position.x>start.x and not p.sprint_enabled,"stick walk")
		drag(2,Pad.BASE+Vector2.RIGHT*97)
		contact(3,Pad.JUMP,true)
		await frames(4)
		contact(3,Pad.JUMP,false)
		await frames(5)
		expect(p.hero.position.y>0.12 and p.sprint_enabled and p.touch_dir.x>0.95,"jump with independent movement finger")
		contact(2,Pad.BASE,false,true)
		expect(p.touch_dir==Vector2.ZERO and not p.sprint_enabled,"cancel releases thumb")
		await frames(48)
		contact(4,Pad.ACT,true)
		await frames(1)
		expect(p.action_time>0,"touch ability")
		contact(4,Pad.ACT,false)
		contact(5,Pad.BASE+Vector2.UP*72,true)
		await tap(KEY_ESCAPE)
		expect(paused and p.touch_dir==Vector2.ZERO and p.hud.pad.owner_id==Pad.EMPTY,"pause clears contact")
		await tap(KEY_ESCAPE)
		drag(5,Pad.BASE+Vector2.LEFT*78)
		expect(p.touch_dir==Vector2.ZERO,"stale drag ignored")
		contact(6,Pad.BASE+Vector2.RIGHT*65,true)
		await tap(KEY_4)
		expect(p.selected==3 and p.touch_dir==Vector2.ZERO and p.move_velocity.is_zero_approx(),"crew switch releases stick")
		contact(7,Pad.BASE+Vector2.UP*96,true)
		p.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
		expect(p.touch_dir==Vector2.ZERO and not p.sprint_enabled and p.hud.pad.owner_id==Pad.EMPTY,"focus loss clears stick")
		await tap(KEY_T)
		expect(not p.hud.pad.visible,"keyboard layout restored")
		app.home()
		await frames(13)
	print("TOUCH_FAILURES=",failures)
	quit(1 if failures else 0)
