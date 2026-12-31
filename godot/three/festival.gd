extends "res://three/course.gd"
# Level 4: Snort's shockwave sends festival drums down their tracks.
var barricade := StaticBody3D.new()
var drums: Array[Node3D] = []
var lanes: Array[Vector3] = []
var pads: Array[Vector3] = []
var rings: Array[MeshInstance3D] = []
var sliding: Array[bool] = []
var docked: Array[bool] = []
var float_cart := Node3D.new()
var float_hit_area: MeshInstance3D
var sign_label: Label3D
var shockwaves := 0

func _ready():
	super._ready()
	select_hero(4)
	hud.update_display()

func build_course():
	number = 4
	has_ball = false
	title = "Festival Square"
	tagline = "Snort shakes the parade back into rhythm."
	instructions = "01    Snort's shockwave pushes two drums onto their pads.\n02    Jump the gap and blast the big drum down its track.\n03    Cross the stage bridge and jump to the square.\n04    Hop the parade float and reach the gate."
	labels = ["DRUM LINE","BIG DRUM","STAGE BRIDGE","FESTIVAL GATE"]
	theme_color = Color("c48cff")
	city.configure(self,false)
	add_child(preload("res://three/level_look.gd").new().setup("festival"))
	city.deck_surface(Vector3(0,0,12.5),6,9)
	city.deck_surface(Vector3(0,0,2.75),10,8)
	city.deck_surface(Vector3(-2,0,-13.05),7.6,7.9)
	city.finish_gate(Vector3(-3,0,-15.2))
	city.hide_fuse(Vector3(0.8,0,-12.7))
	for at in [Vector3(0,0,9.0),Vector3(0,0,4.4),Vector3(-3,0,-10.2)]:
		city.pickup(at)
	city.arrows(Vector3(0,0,8.53))
	add_child(barricade)
	barricade.position = Vector3(0,0.75,10.2)
	# Wider than the deck, so nobody can hop around the end in mid-air.
	city.collider(barricade,Vector3(10.4,1.5,0.4))
	for i in range(4):
		city.block(barricade,Vector3(0,0.55-0.36*i,0),Vector3(6.3,0.3,0.36), Color("6b3fa0") if i%2 else Color("c48cff"))
	sign_label = city.signboard(barricade,Vector3(0,0.95,0.22),"DRUMS   /   SHOCKWAVE",44,City.MILK)
	sign_label.hide()
	add_drum(Vector3(-1.2,0,11.5),Vector3.LEFT,1.25,0.42)
	add_drum(Vector3(1.2,0,11.5),Vector3.RIGHT,1.25,0.42)
	add_drum(Vector3(2.5,0,2.75),Vector3.FORWARD,3.0,0.62)
	# Bunting over the square, decoration only.
	var flags := [Color("c48cff"),City.GOLD,City.MINT,Color("ff7ad9")]
	for i in range(9):
		city.block(city,Vector3(-4.6+i*1.15,2.7,6.2),Vector3(0.38,0.38,0.05),flags[i%4],true).rotation.z = PI/4
		city.block(city,Vector3(-4.6+i*1.15,2.7,-9.4),Vector3(0.38,0.38,0.05),flags[(i+2)%4],true).rotation.z = PI/4
	add_child(float_cart)
	City.Art.oval(float_cart,Vector3.ZERO,Vector3(0.62,0.4,0.44),Color("9b5de5"),0.2)
	for s in [-1,1]:
		city.block(float_cart,Vector3(0.58*s,0.05,0),Vector3(0.25,0.58,0.6),City.INK)
	city.block(float_cart,Vector3(0,0.5,0),Vector3(0.18,0.6,0.18),City.GOLD,true)
	float_hit_area = city.rim(city,Vector3(-3,0.05,-11.45),0.75,City.RED)
	tick_course(0.0)

func add_drum(at: Vector3, dir: Vector3, travel: float, radius: float):
	var d := Node3D.new()
	city.add_child(d)
	d.position = at
	City.Art.cylinder(d,Vector3(0,radius*0.9,0),radius,radius*1.8,Color("ff7ad9"))
	city.rim(d,Vector3(0,radius*1.8+0.03,0),radius*0.95,City.MILK)
	city.rim(d,Vector3(0,radius*0.9,0),radius+0.02,City.GOLD)
	var pad := at + dir*travel
	rings.append(city.rim(city,pad+Vector3.UP*0.05,radius+0.14,City.GOLD))
	for k in range(5):
		city.block(city,at+dir*(travel*(k+0.5)/5.0)+Vector3.UP*0.022,Vector3(0.14,0.035,0.14),City.MILK,true)
	drums.append(d)
	lanes.append(dir)
	pads.append(pad)
	sliding.append(false)
	docked.append(false)

func smooth_parts() -> Array: return drums+[float_cart,float_hit_area]

# The drums are heavy. Pigs walk around them.
func solids() -> Array:
	return [[drums[0].position,0.78,0.76],[drums[1].position,0.78,0.76],[drums[2].position,0.98,1.12]]

func begin_level():
	super.begin_level()
	sign_label.show()

func after_action():
	if selected != 4: return
	shockwaves += 1
	fx.fire(hero.position+Vector3.UP*0.3,22,2.6,true)
	var pushed := false
	for i in range(drums.size()):
		if docked[i] or sliding[i]: continue
		if (i < 2 and step != 0) or (i == 2 and step != 1): continue
		var away := drums[i].position - hero.position
		away.y = 0
		if away.length() < 2.6 and away.normalized().dot(lanes[i]) > 0.45:
			sliding[i] = true
			pushed = true
	if pushed: cues.cue("power")
	elif step < 2 and not sliding.has(true): tell("Stand behind a drum, on the side away from its pad")

func tick_course(dt: float):
	for i in range(drums.size()):
		if not sliding[i]: continue
		var d := drums[i]
		d.position = d.position.move_toward(pads[i],5.0*dt)
		d.rotation.y += dt*6.0
		if d.position.distance_to(pads[i]) < 0.01:
			sliding[i] = false
			docked[i] = true
			rings[i].material_override.albedo_color = City.MINT
			fx.fire(pads[i],14,1.8,true)
			cues.cue("plate")
	if step == 0 and docked[0] and docked[1]:
		barricade.hide()
		barricade.collision_layer = 0
		step = 1
		cues.cue("relay")
		save_at(Vector3(0,0,9.4))
	elif step == 1 and docked[2]:
		city.deck_surface(Vector3(-3,0,-4.625),3.4,6.75,Color("5b4a8a"))
		city.arrows(Vector3(-3,0,-7.52))
		step = 2
		save_at(Vector3(-3,0,0.68))
	float_cart.position = Vector3(-2+sin(level_time*1.54)*2.9,0.37,-11.45)
	float_hit_area.position.x = float_cart.position.x

func after_move():
	var pos := hero.position
	if step==2 and on_ground and pos.z < -9.04:
		step = 3
		save_at(Vector3(-3,0,-9.95))
		cues.cue("relay")
	if step==3 and absf(pos.z+11.45)<0.5 and absf(pos.x-float_cart.position.x)<0.76 and pos.y<0.62:
		die("Parade float")

func target() -> Vector3:
	if step==0: return Vector3(0,0,11.5)
	if step==1: return Vector3(0,0,7.95) if hero.position.z>7.6 else Vector3(2.5,0,4.4)
	if step==2: return Vector3(-3,0,-0.67) if hero.position.z>0.95 else Vector3(-3,0,-9.52)
	return city.exit_point

func hint() -> String:
	if step==0:
		if selected != 4: return "Snort (5)   /   Stand between the two drums"
		return "Space between the drums sends both down their tracks."
	if step==1:
		if hero.position.z>7.6: return "Keep moving forward. Jump (J) at the white edge."
		if selected != 4: return "Switch to Snort (5) for the big drum."
		return "Get behind the big drum, across from its pad. Space."
	if step==2: return "Follow the mint arrow left. Jump (J) at the white edge."
	return "Jump the parade float or dodge it. Run to the lit gate."
