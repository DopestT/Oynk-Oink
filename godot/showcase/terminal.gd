extends Node3D
const D = preload("res://showcase/design.gd")
const Art = preload("res://game/art.gd")
const City = preload("res://three/city.gd")
const SPOT := Vector3(1.20,0,0)
# Level rows in the chooser, in pixels apart.
const ROW := 78
var city := City.new()
var cam := Camera3D.new()
var ui := CanvasLayer.new()
var set_piece := Node3D.new()
var actor: Node3D
var animator: AnimationPlayer
var roster := 0
var elapsed := 0.0
var idle := 0.0
var rows: Array[Button] = []
var index := 0
var play: Button
var singer: Button
var tune: Button
var dots: Array[Panel] = []
var active_row: Panel
var prize := false

var rails: Array[Node3D] = []
var paper: Array[MeshInstance3D] = []
var director
var crew: Array[Node3D] = []

func _ready():
	director = get_node("/root/Circuit")
	director.boot()
	prize = director.ending
	get_window().title = "OINKOYNK    /    Oynkopolis"
	add_child(ui)
	build_set()
	draw_backdrop()
	if prize:
		draw_end()
	else:
		draw_map()
		pick(0)
	tune = D.button(ui,Rect2(941,26,145,43),director.music_text(),adjust_music,Color("151730e8"),16)
	D.button(ui,Rect2(1096,26,142,43),"Full screen   F",director.fullscreen,Color("151730e8"),16)

func adjust_music():
	director.change_volume()
	tune.text = director.music_text()

func build_set():
	var sky := WorldEnvironment.new()
	sky.environment = Environment.new()
	sky.environment.background_mode = Environment.BG_COLOR
	sky.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	add_child(sky)
	var key := DirectionalLight3D.new()
	key.shadow_enabled = true
	add_child(key)
	add_child(city)
	city.configure(self,prize)
	city.marker.hide()
	var env := sky.environment
	env.background_color = Color("ffa990") if prize else Color("302a55")
	env.fog_light_color = Color("ffae82") if prize else Color("653a78")
	env.fog_density = 0.021
	env.ambient_light_energy = 0.64
	key.rotation_degrees = Vector3(-39,33,0)
	key.light_energy = 0.71
	var glow := OmniLight3D.new()
	add_child(glow)
	glow.position = SPOT+Vector3(2,2.5,-1.6)
	glow.light_color = Color("8df6ff")
	glow.light_energy = 2.3
	glow.omni_range = 5
	add_child(cam)
	cam.current = true
	cam.fov = 40.0
	# The finale stands further back so all eight pigs fit beside the panel.
	cam.position = Vector3(-0.3,1.5,5.7) if prize else Vector3(0,1.38,4.08)
	cam.look_at(Vector3(cam.position.x,0.85,0))
	add_child(set_piece)
	set_piece.position = SPOT
	var rad := 1.13
	if prize: rad = 3.2
	for layer in [[-0.61,0.68,D.NIGHT,0.14],[-0.23,0.08,D.PETAL,0.10],[-0.15,0.12,Color("24345b"),0.05],[-0.07,0.035,D.SEA,0.025],[-0.03,0.06,Color("485789"),0.0]]:
		Art.cylinder(set_piece,Vector3(0,layer[0],0),rad+layer[3],layer[1],layer[2])
	city.rim(set_piece,Vector3(0,0.01,0),rad-0.05,D.SUN)
	city.rim(set_piece,Vector3(0,0.011,0),rad-0.22,D.PAPER)
	for i in range(24):
		var a := TAU*i/24.0
		city.block(set_piece,Vector3(sin(a)*rad,-0.44,cos(a)*rad)*Vector3(1.14,1,1.14),Vector3(0.175,0.146,0.05),D.SUN if i%4==0 else D.PETAL,true).rotation.y = a
	# Train cars carry the light from the plant across the rooftops.
	for j in range(2):
		var train := Node3D.new()
		add_child(train)
		rails.append(train)
		var z := -11.0-7*j
		var y := 0.1+3*j
		city.block(self,Vector3(0,y-0.54,z),Vector3(56,0.25,0.9),D.INK)
		city.block(self,Vector3(0,y-0.4,z+0.44),Vector3(56,0.055,0.045),D.PETAL,true)
		for i in range(4):
			var car := city.block(train,Vector3(i*2.64,y,z),Vector3(2.55,0.71,0.88),Color("543755"))
			city.block(car,Vector3(0,0.39,0),Vector3(2.23,0.08,0.78),D.PETAL,true)
			for w in range(4):
				city.block(car,Vector3(w*0.57-0.86,0.04,0.46),Vector3(0.42,0.36,0.04),D.SUN if j==0 else D.SEA,true)
	var disc := Vector3(1.87,1.02,-2.32)
	for i in range(2):
		var ring := city.rim(self,disc,1.74+i*0.13,D.SUN if i==0 else D.PETAL)
		ring.rotation.x = PI*0.5
		ring.scale = Vector3.ONE*1.02
	for i in range(16):
		var a := TAU*i/16.0
		var ray := city.block(self,disc+Vector3(cos(a),sin(a),0)*2.04,Vector3(0.15 if i%2 else 0.24,0.04,0.04),D.SEA if i%4==0 else D.PAPER,true)
		ray.rotation.z = a
	for i in range(92 if prize else 24):
		var bit := city.block(self,Vector3.ZERO,Vector3(0.043,0.089,0.012) if prize else Vector3.ONE*0.018,[D.PETAL,D.PAPER,D.SUN,D.SEA][i%4],true)
		paper.append(bit)

func draw_backdrop():
	var background := Control.new()
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(background)
	background.draw.connect(func():
		background.draw_colored_polygon(PackedVector2Array([Vector2.ZERO,Vector2(712,0),Vector2(612,800),Vector2(0,800)]),Color("0b102cc7"))
		background.draw_colored_polygon(PackedVector2Array([Vector2.ZERO,Vector2(687,0),Vector2(587,800),Vector2(0,800)]),D.NIGHT)
		for i in range(24):
			background.draw_line(Vector2(667-3.9*i,14+31*i),Vector2(659-3.9*i,34+31*i),Color("353452"),4)
		for i in range(16):
			background.draw_line(Vector2(0,190+22*i),Vector2(475,22*i-40),Color("191b37"),1.6)
	)
	background.size = Vector2(1280,800)

func logo():
	var mast := Node2D.new()
	ui.add_child(mast)
	mast.position = Vector2(50,42)
	mast.rotation_degrees = -3
	for i in range(2):
		var x := 0 if i==0 else 244
		var title := D.label(mast,Vector2(x,0),"OINK" if i==0 else "OYNK",93,D.PAPER if i==0 else D.PETAL)
		title.add_theme_font_override("font",D.typeface(1.65,-4,0.19))
		title.add_theme_color_override("font_shadow_color",Color("8b365e") if i else Color("6a5679"))
		title.add_theme_constant_override("shadow_offset_x",1)
		title.add_theme_constant_override("shadow_offset_y",8)
		title.add_theme_constant_override("outline_size",4)
		title.add_theme_color_override("font_outline_color",D.NIGHT)
	D.label(ui,Vector2(65,163),"OYNKOPOLIS",26,D.SEA,1.15,12)
	for i in range(D.TRACK.size()):
		var stripe := D.panel(ui,Rect2(457+i*35,174,26,8),D.TRACK[i],1)
		stripe.rotation_degrees = -4

func draw_map():
	logo()
	D.label(ui,Vector2(62,235),"CHOOSE A LEVEL",15,D.LILAC,0.87,3)
	D.label(ui,Vector2(414,235),"%d / %d MEDALS" % [director.earned(),director.medal_count()],15,D.SUN,0.85,1)
	active_row = D.panel(ui,Rect2(55,277,515,76),D.SEA,18)
	for i in range(D.TITLES.size()):
		var row := D.button(ui,Rect2(59,281+ROW*i,507,68),"",director.launch.bind(i+1),D.INK)
		rows.append(row)
		row.name = "Level%d" % (i+1)
		row.add_theme_stylebox_override("hover",D.box(Color("2e3557"),14))
		row.add_theme_stylebox_override("pressed",D.box(Color("404779"),14))
		row.mouse_entered.connect(focus.bind(i))
		D.label(row,Vector2(18,13),"0%d"%(i+1),28,D.TRACK[i],1.15)
		D.label(row,Vector2(83,6),D.TITLES[i],21,D.PAPER,0.82)
		var score: String = "Best    "+D.time(director.best[i]) if director.best[i] else ["Restore power","Open the route","Catch the first tram","Wake the parade"][i]
		D.label(row,Vector2(84,36),score,15,D.LILAC,0.35)
		for k in range(3):
			var won = [director.best[i],director.fuses&(1<<i),director.clean&(1<<i)][k]
			var diamond := D.panel(row,Rect2(388+39*k,22,19,19),D.SUN if won else Color("394361"),4)
			diamond.rotation_degrees = 45
			D.panel(diamond,Rect2(5,5,9,9),D.PAPER if won else D.INK,2)
	D.label(ui,Vector2(62,598),"Earn medals for a clear, the hidden fuse and a no-hit run.",15,D.LILAC,0.28)
	play = D.button(ui,Rect2(59,628,507,64),"",play_now,D.SEA,20)
	play.name = "Play"
	focus(director.next_level()-1)
	if not OS.has_feature("web"): D.button(ui,Rect2(59,714,99,45),"Quit",director.close_game)
	D.label(ui,Vector2(181,725),"↑ ↓    Select      Return    Play      T    Touch pad" if director.stored else "Could not save. Records are in memory.",15,D.LILAC,0.47)
	D.button(ui,Rect2(718,664,64,62),"‹",cycle.bind(-1),D.NIGHT,32)
	D.button(ui,Rect2(1156,664,64,62),"›",cycle.bind(1),D.NIGHT,32)
	singer = D.button(ui,Rect2(792,664,354,62),"",preview,D.NIGHT,21)
	singer.name = "Signature"
	for i in range(8):
		dots.append(D.panel(ui,Rect2(837+34*i,736,25,5),D.LILAC,3))
	D.label(ui,Vector2(816,748),"← →    Crew      Space    Preview ability",15,D.PAPER,0.55).add_theme_constant_override("outline_size",5)

func focus(i: int):
	index = posmod(i,D.TITLES.size())
	active_row.position.y = 277+ROW*index
	active_row.add_theme_stylebox_override("panel",D.box(D.TRACK[index],18))
	var verb := "Replay" if director.best[index] else "Continue" if director.clear_count() and index==director.next_level()-1 else "Play"
	play.text = verb+"     /     "+D.TITLES[index]+"     →"

func play_now(): director.launch(index+1)

func draw_end():
	D.label(ui,Vector2(62,79),"OINKOYNK     /     OYNKOPOLIS",18,D.PETAL,1.0,3)
	D.label(ui,Vector2(56,126),"City lights",76,D.PAPER,1.4)
	D.label(ui,Vector2(62,238),"Power restored. The bakery is open.\nThe first tram runs and the parade is back.",22,D.SEA,0.54)
	for i in range(D.TITLES.size()):
		var line := D.panel(ui,Rect2(60,347+i*52,483,46),D.INK)
		D.label(line,Vector2(16,8),"0%d    %s" % [i+1,D.TITLES[i]],20,D.TRACK[i])
		D.label(line,Vector2(363,9),D.time(director.best[i]),19,D.PAPER)
	D.label(ui,Vector2(62,320),"PERSONAL BESTS",14,D.LILAC,0.8,3)
	var recap := "Tour    "+D.time(director.total) if director.total else "All four levels cleared"
	D.label(ui,Vector2(62,562),recap+"       /       %d of %d medals" % [director.earned(),director.medal_count()],20,D.SUN)
	D.label(ui,Vector2(62,603),"Every medal. A perfect city!" if director.earned()==director.medal_count() else "Replay a level to collect the remaining medals.",16,D.LILAC,0.35)
	D.button(ui,Rect2(60,676,483,64),"Level select      /      Return",director.home,D.SEA,21)
	for i in range(8):
		var model := make_actor(i)
		crew.append(model)
		model.scale = Vector3.ONE*(0.42 if i<3 else 0.34)
		model.position = SPOT+Vector3((i-1)*0.61,0,0.98) if i<3 else SPOT+Vector3((i-5)*0.60,0.67,-0.13)
		if i>=3: Art.cylinder(self,model.position-Vector3.UP*0.35,0.31,0.7,D.INK)
	D.label(ui,Vector2(777,694),"T H E    O Y N K O P O L I S    C R E W",17,D.PAPER).add_theme_constant_override("outline_size",6)

func make_actor(i: int) -> Node3D:
	var model: Node3D = load("res://art/%s.glb" % D.CREW[i]).instantiate()
	add_child(model)
	var player := model.find_child("AnimationPlayer",true,false) as AnimationPlayer
	player.get_animation("Idle").loop_mode = Animation.LOOP_LINEAR
	player.play("Idle")
	return model

func cycle(direction: int): pick(posmod(roster+direction,8))

func pick(i: int):
	if is_instance_valid(actor): actor.queue_free()
	roster = i
	actor = make_actor(i)
	animator = actor.find_child("AnimationPlayer",true,false) as AnimationPlayer
	actor.position = SPOT
	actor.rotation.y = -0.42
	var target := [0.90,0.82,0.82,0.84,0.86,0.80,0.92,0.79][i] as float
	actor.scale = Vector3.ONE*target*0.86
	actor.create_tween().tween_property(actor,"scale",Vector3.ONE*target,0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	singer.text = D.CREW[i]+"    /    "+("Magnetic pull" if i==5 else D.KEYS[i])
	for n in range(8): dots[n].modulate = Color.WHITE if n==i else Color("66617d")
	idle = 0

func preview():
	if is_instance_valid(animator) and animator.has_animation(D.KEYS[roster]):
		animator.play(D.KEYS[roster],0.11)
		animator.queue("Idle")
	idle = 0

func _unhandled_key_input(event):
	if not (event is InputEventKey and event.pressed and not event.echo): return
	if prize:
		if event.keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_ESCAPE,KEY_SPACE]: director.home()
		return
	match event.keycode:
		KEY_UP: focus(index-1)
		KEY_DOWN: focus(index+1)
		KEY_LEFT: cycle(-1)
		KEY_RIGHT: cycle(1)
		KEY_SPACE: preview()
		KEY_ENTER, KEY_KP_ENTER: play_now()
		_:
			if event.keycode>=KEY_1 and event.keycode<=KEY_8: pick(event.keycode-KEY_1)

func _process(dt):
	elapsed += dt
	for i in range(2):
		rails[i].position.x = fposmod(elapsed*(3.1 if i==0 else -2.4)+i*14+15,46)-25
	for i in range(paper.size()):
		var bit := paper[i]
		bit.position = Vector3(1.2+1.63*sin(23.1*i)+sin(elapsed+i)*0.14,fposmod(i*1.81+elapsed*(-0.97 if prize else 0.27),3.8)-1,cos(i*9.3)*1.6-0.4)
		bit.rotation = Vector3(i+elapsed*1.7,elapsed,elapsed*1.6)
	if prize:
		for i in range(8):
			crew[i].position.y = (0.0 if i<3 else 0.67)+maxf(0,sin(elapsed*4.4+i*0.92))*0.11
	else:
		idle += dt
		actor.rotation.y = -0.38+0.18*sin(elapsed*1.6)
		if idle>12.0: cycle(1)
