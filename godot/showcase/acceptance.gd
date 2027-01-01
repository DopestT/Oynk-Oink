extends "res://three/route.gd"
const App = preload("res://showcase/circuit.gd")
var app
var profile: String

func verify(ok: bool, message: String):
	print("PASS " if ok else "FAIL ",message)
	if not ok: failures += 1

func frames(n:=6):
	for i in range(n): await process_frame

func click(b: Button):
	var spot := b.get_global_rect().get_center()
	for down in [true,false]:
		var e := InputEventMouseButton.new()
		e.position = spot
		e.global_position = spot
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		root.push_input(e,true)
		await process_frame

func run():
	profile = OS.get_environment("PLANT_CAPTURE")
	if profile=="": profile = OS.get_user_data_dir()+"/test"
	profile += "-isolated-"+str(OS.get_process_id())+"-"
	OS.set_environment("OINK_TEST_PROFILE",profile)
	change_scene_to_file(App.HOME)
	await frames(36)
	app = root.get_node("Circuit")
	verify(app.active and app.path==profile and app.earned()==0,"isolated start")
	if failures: quit(1); return
	await shot("menu")
	if movie: await frames(72)
	await tap(KEY_DOWN)
	verify(current_scene.index==1,"keyboard level select")
	await tap(KEY_UP)
	for i in range(8):
		await tap(KEY_1+i)
		await tap(KEY_SPACE)
		verify(current_scene.animator.current_animation==current_scene.D.KEYS[i],"signature "+current_scene.D.CREW[i])
		if movie: await frames(26)
		else: await frames(16)
		if capture: await shot("hero"+str(i+1))
	if "--portraits" in OS.get_cmdline_user_args():
		print("PORTRAITS_FAILURES=",failures)
		quit(failures); return
	await tap(KEY_1)
	await click(current_scene.play)
	await frames(22)
	verify(app.place==1,"play button loads Power Plant")
	if failures: quit(1); return
	await tap(KEY_ENTER)
	await tap(KEY_ESCAPE)
	var frozen: float = current_scene.level_time
	await frames(23)
	verify(paused and app.overlay.visible and current_scene.level_time==frozen,"pause freezes clock")
	await shot("pause")
	await click(app.music_button)
	verify(app.volume==0 and app.stored,"mute saved")
	await click(app.music_button)
	await click(app.music_button)
	await tap(KEY_ESCAPE)
	verify(not paused and not app.overlay.visible and app.volume==2,"resume and restore music")
	await tap(KEY_R)
	await frames(9)
	verify(not current_scene.level_started,"restart resets state")
	p = current_scene
	for i in range(12): await process_frame
	await plant_run()
	if failures==0: await go_next(2)
	if failures==0: await alley_run()
	if failures==0: await go_next(3)
	if failures==0: await rush_run()
	if failures==0: await go_next(4)
	if failures==0: await festival_run()
	if failures: quit(1); return
	verify(app.stored and app.earned()==12 and app.total>0,"all twelve medals saved")
	await tap(KEY_ENTER)
	await frames(40)
	verify(app.ending and app.place==0 and current_scene.crew.size()==8,"ensemble finale")
	await shot("ending")
	if movie: await frames(108)
	await tap(KEY_ENTER)
	await frames(32)
	verify(not app.ending and not has_meta(Tour.KEY),"return to level selection")
	await shot("records")
	var reader = App.new()
	reader.path = profile
	reader.load_records()
	verify(reader.best==app.best and reader.earned()==12 and reader.volume==2,"reload persistent medals and times")
	reader.save_records()
	var torn := FileAccess.open(profile+str(reader.generation%2)+".json",FileAccess.WRITE)
	torn.store_string('{"broken":')
	torn.close()
	reader.generation = 0
	reader.best = [0,0,0,0]
	reader.load_records()
	verify(reader.best==app.best and reader.generation==app.generation,"recover after interrupted write")
	reader.free()
	await click(current_scene.rows[2])
	await frames(12)
	verify(app.place==3,"direct level selection")
	await click(app.pause_key)
	verify(paused and app.overlay.visible,"menu from briefing")
	for child in app.overlay.get_child(0).get_children():
		if child is Button and child.text=="Level select":
			await click(child)
			break
	await frames(12)
	verify(app.place==0 and not paused,"leave through pause menu")
	print("ACCEPTANCE_FAILURES=",failures)
	quit(1 if failures else 0)
