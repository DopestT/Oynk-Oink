extends "res://three/course.gd"
const MARK := Vector3(-2.45,0,3.65)
const PAD := Vector3(1.9,0.4,0.38)
var sign_label: Label3D
var barricade := StaticBody3D.new()
var first_lever := false
var banked := false
var lever_one: MeshInstance3D
var lever_two: MeshInstance3D
var steam := Node3D.new()
var grate: MeshInstance3D
var bot := Node3D.new()
var bot_hit_area: MeshInstance3D
var hot := false
var steam_clock := 0.0

func build_course():
	title = "Service Alley"
	tagline = "Get the bakery delivery route moving."
	instructions = "01    Porkchop smashes the shutters.\n02    Jump the gap and bank the ball.\n03    Cross the steam bridge and jump again.\n04    Dodge the courier and reach the exit."
	labels = ["SHUTTERS","BANK SHOT","STEAM BRIDGE","DELIVERY GATE"]
	city.configure(self,false)
	add_child(preload("res://three/level_look.gd").new().setup("alley"))
	city.deck_surface(Vector3(0,0,12.5),6,9)
	city.deck_surface(Vector3(0,0,2.75),10,8)
	city.deck_surface(Vector3(-2,0,-13.05),7.6,7.9)
	city.finish_gate(Vector3(-3,0,-15.2))
	city.hide_fuse(Vector3(0.8,0,-12.7))
	for at in [Vector3(0,0,9.72),Vector3(-3,0,0.04),Vector3(-3,0,-10.2)]:
		city.pickup(at)
	city.arrows(Vector3(0,0,8.53))
	add_child(barricade)
	barricade.position = Vector3(0,1.05,11.25)
	# Wider than the deck, so nobody can hop around the end in mid-air.
	city.collider(barricade,Vector3(10.4,2.1,0.45))
	for i in range(6):
		city.block(barricade,Vector3(0,0.86-0.342*i,0),Vector3(6.3,0.32,0.42), Color("b33e57") if i%2 else Color("ee645c"))
	for x in [-2.88,2.88]:
		city.block(barricade,Vector3(x,0,0.23),Vector3(0.2,2.1,0.11),City.GOLD)
	sign_label = city.signboard(barricade,Vector3(0,0.08,0.25),"02   /   SMASH",53,City.MILK)
	sign_label.hide()
	home = Vector3(-1.2,0.42,3.65)
	# The copper bank takes the ball north after it passes the first lever.
	lever_one = city.rim(city,Vector3(0.48,0.056,3.65),0.49,City.GOLD)
	lever_two = city.rim(city,Vector3(PAD.x,0.056,PAD.z),0.63,City.GOLD)
	for i in range(7):
		city.block(city,Vector3(-0.96+i*0.435,0.022,3.65),Vector3(0.27,0.035,0.088),City.MILK,true)
		city.block(city,Vector3(1.9,0.022,0.68+i*0.435),Vector3(0.088,0.035,0.27),City.MILK,true)
	city.block(city,Vector3(2.24,0.23,3.98),Vector3(1.86,0.45,0.21),City.GOLD).rotation.y = PI/4
	city.rim(city,MARK+Vector3.UP*0.045,0.50,City.MINT)
	city.arrows(Vector3(-2.45,0,3.65),-PI/2,City.MINT)
	city.signboard(city,Vector3(0.48,0.4,3.02),"I",31,City.MILK)
	city.signboard(city,Vector3(1.9,0.45,-0.27),"II",31,City.MILK)
	add_child(steam)
	steam.position = Vector3(-3,0,-4.53)
	steam.hide()
	grate = city.block(steam,Vector3(0,0.03,0),Vector3(3.4,0.06,1.04),City.INK)
	for i in range(8):
		city.block(steam,Vector3(i*0.42-1.47,0.074,0),Vector3(0.14,0.044,0.92),City.INK)
		var jet := City.Art.cylinder(steam,Vector3(i*0.42-1.47,0.4,0),0.081,0.77,City.MILK)
		jet.name = "Jet%d" % i
	add_child(bot)
	City.Art.oval(bot,Vector3.ZERO,Vector3(0.6,0.37,0.42),Color("e05a46"),0.2)
	for s in [-1,1]:
		city.block(bot,Vector3(0.58*s,0.05,0),Vector3(0.25,0.58,0.6),City.INK)
	city.block(bot,Vector3(0,0,0.41),Vector3(0.62,0.12,0.09),City.RED,true)
	bot_hit_area = city.rim(city,Vector3(-3,0.05,-11.45),0.75,City.RED)
	tick_course(0.0)

func smooth_parts() -> Array: return [bot,bot_hit_area]

func begin_level():
	super.begin_level()
	sign_label.show()

func lined_up() -> bool:
	return step==1 and on_ground and hero.position.distance_to(MARK)<=0.50 \
		and practice_ball.position.distance_to(home)<0.12 and practice_ball.linear_velocity.length()<0.3

func play_action():
	# Only assist a fresh, stationary ball from the marked kick zone. Other shots
	# keep their actual angle and must still pass both physical receivers.
	var guided := selected==0 and lined_up() and respawn_delay<=0 and not level_finished
	super.play_action()
	if guided:
		action_facing = Vector3.RIGHT
		practice_ball.linear_velocity = Vector3(5.25,1.55,0)

func after_action():
	if step==0 and selected==1 and absf(hero.position.x)<3.35 and absf(hero.position.z-11.25)<1.95 and hero.position.y>=-0.05:
		barricade.hide()
		barricade.collision_layer = 0
		step = 1
		fx.fire(hero.position+Vector3.FORWARD,24,2.7,true)
		cues.cue("power")
		save_at(Vector3(0,0,9.58))

func reset_mechanism():
	first_lever = false
	banked = false
	lever_one.material_override.albedo_color = City.GOLD

func tick_course(dt: float):
	var ball := practice_ball.position
	if step == 1:
		if not first_lever and absf(ball.z-3.65)<0.5 and absf(ball.x-0.48)<0.41 and ball.y < 1.3:
			first_lever = true
			lever_one.material_override.albedo_color = City.MINT
			cues.cue("pickup")
		if first_lever and not banked and ball.x>=1.83 and absf(ball.z-3.65)<0.65 and practice_ball.linear_velocity.x>0:
			banked = true
			practice_ball.position = Vector3(1.9,0.43,ball.z)
			practice_ball.linear_velocity = Vector3(0,0,-5.6)
			practice_ball.angular_velocity = Vector3(-13,0,0)
			fx.fire(ball,9,1.6)
		if banked and ball.distance_to(PAD)<0.57:
			lock_ball(PAD)
			lever_two.material_override.albedo_color = City.MINT
			city.deck_surface(Vector3(-3,0,-4.625),3.4,6.75,Color("416b73"))
			city.arrows(Vector3(-3,0,-7.52))
			steam.show()
			step = 2
			cues.cue("plate")
			save_at(Vector3(-3,0,0.68))
	steam_clock = fmod(level_time,3.6)
	hot = steam_clock>=2.3
	grate.material_override.albedo_color = City.RED if hot else (City.GOLD if steam_clock>1.76 else City.MINT)
	for i in range(8):
		var jet := steam.get_node("Jet%d" % i) as MeshInstance3D
		jet.visible = hot
		if hot: jet.scale.y = 0.77+0.22*sin(level_time*19+i)
	bot.position = Vector3(-2+sin(level_time*1.54)*2.9,0.37,-11.45)
	bot_hit_area.position.x = bot.position.x

func after_move():
	var pos := hero.position
	if step==2 and hot and absf(pos.z+4.53)<0.55 and pos.y<0.58:
		die("Steam vent")
	elif step==2 and on_ground and pos.z < -9.04:
		step = 3
		save_at(Vector3(-3,0,-9.95))
		cues.cue("relay")
	if step==3 and absf(pos.z+11.45)<0.5 and absf(pos.x-bot.position.x)<0.76 and pos.y<0.62:
		die("Courier collision")

func target() -> Vector3:
	if step==0: return Vector3(0,1.0,11.25)
	if step==1: return Vector3(0,0,7.95) if hero.position.z>7.6 else Vector3(-2.45,0,3.65)
	if step==2: return Vector3(-3,0,-0.67) if hero.position.z>0.95 else Vector3(-3,0,-9.52)
	return city.exit_point

func hint() -> String:
	if step==0: return "Porkchop (2)   /   Space by the red shutters"
	if step==1:
		if hero.position.z>7.6: return "Keep moving forward. Jump (J) at the white edge."
		if banked or (first_lever and practice_ball.linear_velocity.length()>0.3):
			return "Watch the copper bank turn the ball."
		if practice_ball.position.distance_to(home)>0.12 and practice_ball.linear_velocity.length()<0.3:
			return "Press B to reset the ball and line up again."
		if lined_up():
			return "Kick right with Oynk (1) and Space."
		return "Stand on the mint circle left of the ball. B resets it."
	if step==2:
		if hero.position.z < -5.5: return "Jump at the white edge and land across the gap."
		if hero.position.z > 0.8: return "Follow the mint arrow to the left bridge."
		return "Red steam! Jump over the grate." if hot else "Cross on mint. Gold warns of a burst."
	return "Jump the courier or dodge it. Run to the lit gate."
