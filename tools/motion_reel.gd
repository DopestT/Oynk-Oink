extends SceneTree
# In-engine movement proof. Each take starts on the same open part of Power
# Plant with the normal player, collider, runtime skeleton and movement code.
const Design = preload("res://showcase/design.gd")
const DT := 1.0/60.0
const MARK := Vector3(-5.0,0,-12.5)
var stage
var follow := Camera3D.new()
var title: Label
var verb: Label
var ribbon: Panel
var ui := CanvasLayer.new()
var audio := AudioStreamPlayer.new()

func _initialize(): call_deferred("film")

func film():
	stage = load("res://three/plant.tscn").instantiate()
	root.add_child(stage)
	current_scene = stage
	stage.set_process(false)
	stage.begin_level()
	stage.hud.dashboard.hide()
	stage.status.get_parent().hide()
	stage.add_child(follow)
	follow.current = true
	follow.fov = 39.5
	var fill := DirectionalLight3D.new()
	stage.add_child(fill)
	fill.rotation_degrees = Vector3(-28,32,0)
	fill.light_color = Color("ccdfff")
	fill.light_energy = 0.18
	for n in stage.get_children():
		if n is DirectionalLight3D: n.light_energy = 0.54
		if n is WorldEnvironment: n.environment.tonemap_exposure = 0.86
	stage.add_child(ui)
	var badge := Design.panel(ui,Rect2(48,44,304,97),Color("0d132ee8"),17)
	Design.label(badge,Vector2(20,13),"OINKOYNK   /   OYNKOPOLIS",14,Design.PETAL,1.0,2)
	title = Design.label(badge,Vector2(19,35),"",34,Design.PAPER,1.25)
	var chip := Design.panel(ui,Rect2(1016,49,212,54),Color("0d132ee8"),14)
	verb = Design.label(chip,Vector2(0,12),"",21,Design.SEA,1.0,2)
	verb.size.x = 212
	verb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Design.panel(ui,Rect2(52,748,1176,6),Color("121932c0"),3)
	ribbon = Design.panel(ui,Rect2(52,748,1,6),Design.SEA,3)
	stage.add_child(audio)
	audio.stream = load("res://showcase/track2.wav")
	audio.volume_db = -7
	audio.play()
	var capture := OS.get_environment("OINK_STILLS")
	var count := 1 if "--sample" in OS.get_cmdline_user_args() else 8
	for n in range(count):
		stage.select_hero(n)
		stage.hero.position = MARK
		stage.walker.position = MARK
		stage.hero.rotation.y = 0.47
		title.text = "0%d    %s" % [n+1,stage.NAMES[n]]
		var top := 0.0
		for f in range(240):
			var t := f*DT
			stage.touch_dir = Vector2.ZERO
			stage.sprint_enabled = false
			if f<79:
				stage.touch_dir = Vector2.RIGHT
				verb.text = "WALK"
			elif f<112:
				stage.touch_dir = Vector2.DOWN
				verb.text = "TURN"
			elif f<201:
				stage.touch_dir = Vector2.LEFT
				stage.sprint_enabled = true
				if f==145: stage.request_jump()
				verb.text = "SPRINT" if f<145 else ("JUMP" if not stage.grounded else "LAND")
			elif f<224:
				stage.touch_dir = Vector2.DOWN
				verb.text = "TURN"
			else: verb.text = "STOP"
			stage._process(DT)
			var at: Vector3 = stage.hero.position
			top = maxf(top,at.y)
			var center := Vector3(at.x,0.98+at.y*0.69,at.z)
			var angle := 0.49-0.24*t
			var distance := 4.75+sin(t*PI/4.0)*0.67
			follow.position = center+Vector3(sin(angle)*distance,0.64-0.13*sin(t*1.57),cos(angle)*distance)
			follow.look_at(center)
			ribbon.size.x = 1176.0*(240*n+f+1)/(240.0*count)
			if n==count-1 and f>194: audio.volume_db = -7-(f-194)*1.43
			if n==count-1 and f==230:
				audio.stop()
				audio.stream = null
			await process_frame
			if not capture.is_empty() and ((f in [40,54,108,130,137,165,202,238] and n==0) or (f==89 and n>0)):
				RenderingServer.force_draw(false)
				var err := root.get_texture().get_image().save_png(capture+"-%d-%d.png" % [n,f])
				if err!=OK: quit(1); return
		print("TAKE ",stage.NAMES[n]," grounded=",stage.grounded," peak=",top," hits=",stage.damage_count)
		if not stage.grounded or top<0.9 or stage.damage_count>0: quit(1); return
	print("TAKES_DONE=",count)
	quit()
