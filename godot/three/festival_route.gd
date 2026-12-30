extends "res://three/route.gd"
# Plays Festival Square start to finish through game inputs only.

func run():
	p = load("res://three/festival.tscn").instantiate()
	root.add_child(p)
	current_scene = p
	for i in range(8): await process_frame
	await tap(KEY_ENTER)
	expect(p.level_started,"festival started")
	await tap(KEY_5)
	expect(p.selected==4,"Snort selected")
	await move_to(2,11.5)
	await tap(KEY_SPACE)
	expect(await wait_for(func(): return p.step==1,2.0),"drum line docked")
	if failures==0:
		await move_to(2,8.33)
		await leap_to(6.11)
		expect(p.hero.position.z<6.6 and p.on_ground,"first crossing")
		await move_to(0,2.5)
		await move_to(2,4.4)
		await tap(KEY_SPACE)
		expect(await wait_for(func(): return p.step==2,2.0),"big drum docked")
	if failures==0:
		await move_to(0,-3.0)
		await move_to(2,-7.66)
		await leap_to(-9.82)
		expect(p.step==3 and p.on_ground,"stage checkpoint")
	if failures==0:
		await move_to(2,-10.36)
		await leap_to(-12.59)
		if bonus:
			await move_to(0,0.84)
			expect(p.secret_found,"festival fuse")
			await move_to(0,-3.0)
		await move_to(2,-14.42)
		Input.action_press("ui_up")
		await wait_for(func(): return p.level_finished,1.5)
		Input.action_release("ui_up")
		expect(p.level_finished and p.damage_count==0,"Festival Square cleared")
		print("FINISH=",p.finish_text.text.replace("\n"," | "))
	print("FESTIVAL_FAILURES=",failures)
	quit(1 if failures else 0)
