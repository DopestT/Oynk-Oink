extends "res://three/course.gd"
const DOCK := Vector3(1.32,0.40,10.1)
const BOARD := 5.15
const STOP := -4.05
const BEAM := 0.35
const SPEED := 2.55
# Begin the prompt just before takeoff. A press during that short lead
# is held until the whole beam fits inside the safe part of the jump arc.
const JUMP_CUE := 1.65
const TAKEOFF := 1.08
var pending_rail_jump := false
var cue_played := false
var tram := AnimatableBody3D.new()
var magnet_pad: MeshInstance3D
var warning_label: Label3D
var beam: MeshInstance3D
var approaching := false
var launch_in := 0.0
var riding := false
var cleared_beam := false
var spindle: Node3D
var minute: MeshInstance3D
var docked := false

func build_course():
	number = 3
	title = "Morning Rush"
	theme_color = Color("ffca68")
	tagline = "Send the first tram across the skyline."
	instructions = "01    Truffle pulls the ball into the dock.\n02    Board the gold tram and stand still.\n03    Jump the red beam on the way across.\n04    Cross the last gap and reach the clock."
	labels = ["COUNTERWEIGHT","BOARDING","LIVE RAIL","CLOCK TOWER"]
	city.configure(self,true)
	add_child(preload("res://three/level_look.gd").new().setup("rush"))
	city.deck_surface(Vector3(0,0,11.77),10,10.54)
	city.deck_surface(Vector3(0,0,-7.7),10,4.6)
	city.deck_surface(Vector3(-2.55,0,-14.13),5.2,5.5)
	city.finish_gate(Vector3(-2.55,0,-15.52))
	city.hide_fuse(Vector3(4.33,0,-9.18))
	city.pickup(Vector3(3.78,0,12.2))
	city.pickup(Vector3(-2.55,0,-8.4))
	city.pickup(Vector3(-2.55,0,-13.17))
	home = Vector3(-3.08,0.42,10.1)
	magnet_pad = city.rim(city,Vector3(DOCK.x,0.052,DOCK.z),0.69,City.GOLD)
	city.rim(city,Vector3(3.76,0.054,10.1),0.66,City.MINT)
	city.signboard(city,Vector3(3.76,0.32,9.15),"06    MAGNET",28,City.MINT)
	for i in range(9):
		city.block(city,Vector3(-2.68+0.46*i,0.03,10.1),Vector3(0.29,0.02,0.085),City.GOLD,true)
	for x in [-2.4,-1.4,-0.4]:
		city.arrows(Vector3(x,0,10.9),-PI/2)
	city.arrows(Vector3(2,0,7.05))
	city.arrows(Vector3(-2.55,0,-9.53))
	# The open track has no invisible floor between the stations.
	for s in [-1,1]:
		var x: float = 2.0 + 1.18*s
		city.block(city,Vector3(x,-0.53,0.5),Vector3(0.16,0.21,12),City.INK)
		city.block(city,Vector3(x,-0.41,0.5),Vector3(0.11,0.04,12),City.GOLD,true)
		var post := Vector3(2+1.98*s,0,BEAM)
		city.block(city,post-Vector3.UP*1.55,Vector3(0.34,5.15,0.38),City.INK)
		city.block(city,post+Vector3.UP*0.52,Vector3(0.42,0.25,0.44),City.RED,true)
	for i in range(10):
		city.block(city,Vector3(2,-0.71,5.75-1.13*i),Vector3(3.2,0.17,0.21),City.INK)
	beam = city.block(city,Vector3(2,0.49,BEAM),Vector3(4.0,0.114,0.13),City.RED,true)
	warning_label = city.signboard(city,Vector3(2.0,1.8,BEAM),"LIVE RAIL",33,City.RED)
	add_child(tram)
	tram.sync_to_physics = false
	tram.position = Vector3(2,-0.2,BOARD)
	city.collider(tram,Vector3(3.1,0.4,2.7))
	city.block(tram,Vector3.ZERO,Vector3(3.12,0.38,2.72),Color("d77d24"))
	for i in range(7):
		city.block(tram,Vector3(0,0.19,0.365*i-1.095),Vector3(2.93,0.028,0.355),Color("feb147"))
	for s in [-1,1]:
		city.block(tram,Vector3(1.44*s,0.24,0),Vector3(0.125,0.12,2.65),City.MILK,true)
		for z in [-0.91,0.91]:
			var wheel := City.Art.cylinder(tram,Vector3(1.34*s,-0.19,z),0.25,0.26,City.INK)
			wheel.rotation.z = PI/2
	city.rim(tram,Vector3(0,0.24,0),0.76,City.MINT)
	make_clock()

func make_clock():
	var center := Vector3(-2.55,5.55,-20)
	city.block(city,center-Vector3.UP*2.65,Vector3(5.1,10.5,3.8),Color("30425c"))
	city.block(city,center+Vector3.UP*2.73,Vector3(5.66,0.34,4.36),City.GOLD)
	var face := City.Art.cylinder(city,center+Vector3(0,0,2),2.16,0.22,City.MILK)
	face.rotation.x = PI/2
	city.rim(city,center+Vector3(0,0,2.14),2.19,City.GOLD).rotation.x = PI/2
	spindle = Node3D.new()
	add_child(spindle)
	spindle.position = center + Vector3(0,0,2.21)
	for i in range(12):
		var a := TAU*i/12.0
		city.block(city,spindle.position+Vector3(sin(a),cos(a),0)*1.81,Vector3(0.095,0.29,0.05),City.INK).rotation.z = -a
	city.block(city,spindle.position+Vector3(-0.42,-0.24,0),Vector3(1.1,0.14,0.08),City.INK).rotation.z = 0.5
	minute = city.block(spindle,Vector3(0,0.72,0.06),Vector3(0.078,1.51,0.09),Color("b43942"))

func smooth_parts() -> Array: return [tram]

func after_action():
	if step==0 and selected==5 and hero.position.distance_to(practice_ball.position)<8.0:
		approaching = true
		cues.cue("power")
		fx.fire(hero.position,12,1.15,true)

func reset_mechanism():
	approaching = false

func reset_movement_input():
	super.reset_movement_input()
	pending_rail_jump = false

func request_jump():
	var gap := hero.position.z - BEAM
	if riding and on_ground and not cleared_beam and gap>TAKEOFF and gap<=JUMP_CUE:
		pending_rail_jump = true
		return
	super.request_jump()

func recover_course():
	if step != 2: return
	# The player can always board again, even after falling behind the tram.
	step = 1
	riding = false
	docked = false
	cleared_beam = false
	cue_played = false
	pending_rail_jump = false
	launch_in = 0
	tram.position.z = BOARD
	beam.show()
	warning_label.text = "LIVE RAIL"
	warning_label.modulate = City.RED

func tick_course(dt: float):
	spindle.rotation.z = -level_time*0.16
	if step == 0 and approaching and practice_ball.position.distance_to(DOCK)<0.59:
		lock_ball(DOCK)
		magnet_pad.material_override.albedo_color = City.MINT
		step = 1
		cues.cue("plate")
		save_at(Vector3(2,0,7.79))
	if step != 2: return
	if launch_in > 0:
		launch_in = maxf(0,launch_in-dt)
		return
	var next := maxf(STOP,tram.position.z-SPEED*dt)
	var dz := next-tram.position.z
	tram.position.z = next
	# Carry the tram’s forward motion through the jump while preserving lateral control.
	if riding:
		walker.position.z += dz
	if pending_rail_jump:
		if not riding or not on_ground or cleared_beam:
			pending_rail_jump = false
		elif walker.position.z-BEAM <= TAKEOFF:
			pending_rail_jump = false
			super.request_jump()
	if not docked and next <= STOP:
		docked = true
		tell("Docked   /   Step onto the blue platform")

func after_move():
	var pos := hero.position
	var local := pos - tram.position
	var over_tram := absf(local.x)<1.64 and absf(local.z)<1.42
	if step == 0 and pos.z < 6.48:
		die("Dock the counterweight first",true)
		return
	if step == 1 and on_ground and over_tram and absf(local.z)<0.77:
		step = 2
		riding = true
		launch_in = 0.87
		cues.cue("power")
		tell("Hold still   /   Get ready to jump")
	if step != 2: return
	riding = over_tram and pos.y > -0.15
	if not over_tram and not docked and on_ground and pos.z>=6.45:
		recover_course()
		tell("Board again when ready")
		return
	var gap := pos.z - BEAM
	if gap <= JUMP_CUE and not cleared_beam and not cue_played and riding:
		cue_played = true
		warning_label.text = "JUMP   J"
		warning_label.modulate = City.GOLD
		cues.cue("ready")
	if not cleared_beam and absf(gap)<0.29 and pos.y<0.59:
		die("Live rail",true)
		return
	if not cleared_beam and gap < -0.34 and over_tram:
		cleared_beam = true
		warning_label.text = "CLEAR"
		warning_label.modulate = City.MINT
		beam.hide()
		cues.cue("relay")
		fx.fire(pos,13,1.35)
	if pos.z < -5.63 and on_ground and cleared_beam:
		step = 3
		riding = false
		save_at(Vector3(2,0,-6.85))
		cues.cue("plate")

func target() -> Vector3:
	match step:
		0: return Vector3(3.76,0,10.1)
		1: return Vector3(2,0,BOARD)
		2: return Vector3(2,0,-6.45) if cleared_beam else Vector3(2,0,BEAM)
		_: return Vector3(-2.55,0,-9.65) if hero.position.z > -9.97 else city.exit_point

func hint() -> String:
	if step==0:
		if hero.position.distance_to(Vector3(3.76,0,10.1))<=0.66:
			return "Truffle (6)   /   Press Space to pull the ball right."
		return "Stand on the mint magnet circle. B resets the ball."
	if step==1: return "Walk onto the gold tram. Stop inside its ring."
	if step==2:
		if docked: return "Walk forward onto the blue platform."
		if cleared_beam: return "Stay aboard until the tram docks."
		if pending_rail_jump or jumping: return "Keep your balance and stay on the tram."
		if hero.position.z-BEAM <= JUMP_CUE: return "Jump now!   /   J"
		return "Ride hands-free. Jump just before the red beam."
	return "Go left to the arrows. Jump the gap to the clock."
