extends "res://character_playground.gd"
# Reuse all eight models, clips, character actions and touch buttons.
const Tour = preload("res://three/tour.gd")
const City = preload("res://three/city.gd")
const START := Vector3(0,0.015,14.4)
var city := City.new()
var hud := preload("res://three/hud.gd").new()
var cues := preload("res://power_plant_audio.gd").new()
var fx := preload("res://game/show_fx.gd").new()
var walker := CharacterBody3D.new()
var number := 2
var title := ""
var tagline := ""
var instructions := ""
var labels := []
var theme_color := Color("ff969c")
var step := 0
var level_time := 0.0
var level_started := false
var level_finished := false
var damage_count := 0
var energy_tokens := 10
var secret_found := false
var start_card: PanelContainer
var finish_card: PanelContainer
var finish_text: Label
var objective_label: Label
var energy_label := Label.new()
var notice := ""
var notice_left := 0.0
var grace := 0.0
var buffered := 0.0
var invincible := 0.0
var camera_goal := Vector3.ZERO
var camera_lead := Vector3.ZERO
var feel := preload("res://game/body_feel.gd").new()
var jump_held := false
var home := Vector3.ZERO
var checkpoint := START
var on_ground := false
var jumping := false
var landing := 0.0
var respawn_delay := 0.0
var ball_locked := false
# A level whose puzzle has no ball sets this to false in build_course().
var has_ball := true

func build_mechanism():
	# These courses have their own receivers and open edges.
	pass

func _ready():
	# The course moves in fixed steps. Blend between them when drawing, so it is
	# just as smooth on a 120 Hz screen. Set this up before anything is built,
	# or parts that never move are drawn in the wrong place. Off by default;
	# smooth() turns it on for the parts that move in _physics_process.
	get_tree().physics_interpolation = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	super._ready()
	for n in get_children():
		if n is StaticBody3D: n.collision_layer = 0
		if n is MeshInstance3D and n.mesh is PlaneMesh: n.hide()
	add_child(city)
	add_child(fx)
	add_child(cues)
	add_child(walker)
	walker.collision_layer = 0
	walker.collision_mask = 1
	walker.floor_snap_length = 0.12
	walker.platform_floor_layers = 0
	var capsule := CollisionShape3D.new()
	capsule.shape = CapsuleShape3D.new()
	capsule.shape.radius = 0.34
	capsule.shape.height = 1.40
	capsule.position.y = 0.70
	walker.add_child(capsule)
	walker.position = START
	hero.position = START
	build_course()
	select_hero(1 if number==2 else 5)
	practice_ball.collision_layer = 4
	practice_ball.collision_mask = 1
	practice_ball.continuous_cd = true
	practice_ball.position = home
	practice_ball.freeze = true
	for side in [-1,1]:
		city.rim(practice_ball,Vector3(0,side*0.14,0),0.39,City.INK)
	var jump := Button.new()
	jump.text = "Jump (J)"
	jump.button_down.connect(func():
		jump_held = true
		request_jump())
	jump.button_up.connect(func(): jump_held = false)
	sprint_button.get_parent().add_child(jump)
	status.get_parent().add_child(energy_label)
	add_child(hud)
	hud.build(self)
	status.get_parent().hide()
	get_window().title = "OINKOYNK    •    %d / %d    %s" % [number,Tour.SCENES.size(),title]
	camera.fov = 48
	camera.position = START+Vector3(-1.5,1.55,3.92)
	camera.look_at(START+Vector3(-1.06,0.81,0))
	city.update(self)
	city.marker.hide()
	if not has_ball: remove_ball()
	for node in [hero,camera,practice_ball,city.marker]+smooth_parts():
		smooth(node)
	warm_up()

func _exit_tree():
	get_tree().physics_interpolation = false

func smooth(node: Node3D):
	node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	node.reset_physics_interpolation()

# Moving parts that a level drives from tick_course().
func smooth_parts() -> Array: return []

func remove_ball():
	home = Vector3(0,-60,0)
	practice_ball.position = home
	practice_ball.hide()
	for b in sprint_button.get_parent().get_children():
		if b is Button and b.text == "Reset Ball": b.hide()

func select_hero(i: int):
	super.select_hero(i)
	if respawn_delay > 0: hero.hide()
	smooth(hero)

func build_course(): pass
func tick_course(_dt: float): pass
func after_move(): pass
func after_action(): pass
func reset_mechanism(): pass
func recover_course(): pass
func target() -> Vector3: return city.exit_point
func hint() -> String: return ""

func begin_level():
	if level_started: return
	level_started = true
	start_card.hide()
	city.marker.show()
	hud.dashboard.show()
	status.get_parent().show()
	practice_ball.freeze = not has_ball
	reset_movement_input()
	camera.fov = 58
	frame(0,true)
	camera.reset_physics_interpolation()
	hud.update_display()

func reset_movement_input():
	super.reset_movement_input()
	if is_instance_valid(hud.pad): hud.pad.clear()
	grace = 0
	buffered = 0
	jump_held = false

func request_jump():
	if level_started and not level_finished and respawn_delay <= 0:
		if not jumping or walker.velocity.y <= 0:
			buffered = 0.11

func reset_ball():
	if not has_ball or not level_started or level_finished: return
	if ball_locked:
		tell("Switch locked in")
		return
	practice_ball.position = home
	practice_ball.linear_velocity = Vector3.ZERO
	practice_ball.angular_velocity = Vector3.ZERO
	practice_ball.sleeping = false
	practice_ball.reset_physics_interpolation()
	reset_mechanism()
	tell("Ball returned")

func play_action():
	if not level_started or level_finished or respawn_delay > 0: return
	var delta_ball := practice_ball.position - hero.position
	if selected in [0,1] and delta_ball.length() < 2.5:
		action_facing = delta_ball.slide(Vector3.UP)
	super.play_action()
	if selected in [0,1,3,4,5] and delta_ball.length() < 2.5:
		fx.fire(practice_ball.position,8,1.35)
	after_action()

func lock_ball(where: Vector3):
	ball_locked = true
	practice_ball.linear_velocity = Vector3.ZERO
	practice_ball.angular_velocity = Vector3.ZERO
	practice_ball.freeze = true
	practice_ball.position = where
	fx.fire(where,18,2.15,true)

func tell(message: String):
	notice = message
	notice_left = 1.45

func save_at(at: Vector3):
	checkpoint = at + Vector3.UP*0.015
	city.rim(city,at+Vector3.UP*0.06,0.68,City.MINT)
	fx.fire(at,12,1.75,true)
	tell("Checkpoint saved")

func die(reason: String, fall := false):
	if respawn_delay > 0 or (not fall and invincible > 0): return
	damage_count += 1
	cues.cue("hit")
	fx.fire(hero.position,16,2.0,true)
	reset_movement_input()
	walker.velocity = Vector3.ZERO
	hero.hide()
	respawn_delay = 0.38
	tell(reason + "   /   Try again")

func revive():
	recover_course()
	walker.position = checkpoint
	hero.position = checkpoint
	walker.velocity = Vector3.ZERO
	hero.show()
	feel.reset(hero)
	jumping = false
	on_ground = false
	landing = 0
	invincible = 1.05
	hero.reset_physics_interpolation()
	park_input()
	frame(0,true)
	camera.reset_physics_interpolation()
	fx.fire(checkpoint,15,1.9,true)

func _process(_delta):
	# Character physics, animation state and camera use one fixed step below.
	pass

# Solid round props the pig walks around: [centre of the base, radius, height].
func solids() -> Array: return []

func meet_ball():
	if not has_ball: return
	var push := clear_of(walker.position,practice_ball.position-Vector3.UP*0.4,0.66,0.8,move_velocity)
	if push == Vector3.ZERO: return
	# A ball rolling at the pig bounces off. A resting one is walked around.
	var away := -push.normalized()
	if not practice_ball.freeze and practice_ball.linear_velocity.dot(away) < -1.2:
		practice_ball.linear_velocity -= away*practice_ball.linear_velocity.dot(away)*1.35
	else: walker.position += push

# Behind the finish card the pig lands and the sparks fade. The clock and the
# controls stay stopped.
func settle(dt: float):
	fx.tick(dt)
	if hero.position.y < -2.0: return
	walker.velocity = Vector3(0,walker.velocity.y-18.0*dt,0)
	walker.move_and_slide()
	on_ground = walker.is_on_floor()
	hero.position = walker.position
	pose_after_move(dt,Vector3.ZERO,on_ground,walker.velocity.y)
	feel.update(hero,dt,0.0,0.0,on_ground)

func _physics_process(dt):
	if level_finished: settle(dt)
	if not level_started or level_finished: return
	level_time += dt
	notice_left = maxf(0,notice_left-dt)
	invincible = maxf(0,invincible-dt)
	fx.tick(dt)
	if respawn_delay > 0:
		respawn_delay = maxf(0,respawn_delay-dt)
		if respawn_delay == 0: revive()
		hud.update_display()
		return
	tick_course(dt)
	if respawn_delay > 0: return
	var before := walker.position
	hero.position = before
	# Inherit the existing movement curve and directional animation.
	travel(dt)
	var run := (hero.position-before) / float(dt)
	walker.velocity.x = run.x
	walker.velocity.z = run.z
	if on_ground and not jumping: grace = 0.09
	else: grace = maxf(0,grace-dt)
	if buffered > 0 and grace > 0:
		walker.velocity.y = 6.5
		grace = 0
		buffered = 0
		jumping = true
		cues.cue("jump")
		feel.takeoff()
	buffered = maxf(0,buffered-dt)
	# A short hang at the top while jump is held. Taps keep the old arc.
	var gravity := 18.0
	if jump_held and jumping and absf(walker.velocity.y) < 1.8: gravity *= 0.7
	walker.velocity.y -= gravity*dt
	var fall := -walker.velocity.y
	walker.move_and_slide()
	var grounded := walker.is_on_floor()
	meet_ball()
	for prop in solids(): walker.position += clear_of(walker.position,prop[0],prop[1],prop[2],move_velocity)
	if grounded and not on_ground and jumping:
		landing = 0.21
		feel.land(fall)
		if fall > 5.0: fx.fire(walker.position+Vector3.UP*0.05,6,1.1)
	if grounded: jumping = false
	on_ground = grounded
	hero.position = walker.position
	pose_after_move(dt,hero.position-before,on_ground,walker.velocity.y)
	landing = maxf(0,landing-dt)
	feel.update(hero,dt,Vector2(move_velocity.x,move_velocity.z).length(),turn_rate,on_ground)
	if hero.position.y < -2.0:
		die("Missed the landing",true)
		return
	if not ball_locked and (practice_ball.position.y < -1.3 or absf(practice_ball.position.x)>12):
		reset_ball()
	after_move()
	if respawn_delay > 0: return
	for item in city.pickups:
		if item.visible and item.position.distance_to(hero.position) < 1.0:
			item.hide()
			energy_tokens += 5
			fx.fire(item.position,7,1.45)
			cues.cue("pickup")
	if not secret_found and city.fuse.position.distance_to(hero.position) < 1.12:
		secret_found = true
		energy_tokens += 10
		tell("Hidden fuse   +10")
		cues.cue("bonus")
		fx.fire(hero.position,21,2.0,true)
	city.update(self)
	hud.update_display()
	frame(dt,false)
	# Running or jumping through the gate both count.
	var past: Vector3 = hero.position-city.exit_point
	if step == 3 and absf(past.x)<1.41 and past.z<0.6 and past.z>-2.5 and past.y>-0.3 and past.y<2.9:
		finish_level()

func frame(dt: float, snap: bool):
	var dest := Vector3(hero.position.x*0.88, maxf(0,hero.position.y-0.7)*0.46, hero.position.z-1.22)
	# Lead along the run, eased on its own so starts and stops don't jolt the view.
	var lead := Vector3(move_velocity.x*0.1,0,move_velocity.z*0.2)
	camera_lead = lead if snap else camera_lead.lerp(lead,1.0-exp(-3.5*dt))
	dest += camera_lead
	camera_goal = dest if snap else camera_goal.lerp(dest,1.0-exp(-10.0*dt))
	var pace := clampf((Vector2(move_velocity.x,move_velocity.z).length()-WALK_SPEED)/(SPRINT_SPEED-WALK_SPEED),0.0,1.0)
	if not snap: camera.fov = lerpf(camera.fov,58.0+4.0*pace,1.0-exp(-4.0*dt))
	camera.position = camera_goal + Vector3(0,6.3,7.2)
	camera.look_at(camera_goal+Vector3.UP*0.33)

func format_time(seconds: float) -> String:
	var ticks := roundi(seconds*100)
	return "%d:%02d.%02d" % [ticks/6000,(ticks/100)%60,ticks%100]

func finish_level():
	if level_finished: return
	level_finished = true
	cues.cue("clear")
	reset_movement_input()
	practice_ball.freeze = true
	status.get_parent().hide()
	hud.dashboard.hide()
	var scores: Dictionary = Tour.record(self,number)
	finish_text.text = "LEVEL CLEAR    /    %s\n%d energy     %s     %d / 1 fuse" % [format_time(level_time),energy_tokens,Tour.hits(damage_count),int(secret_found)]
	var count := Tour.SCENES.size()
	if scores.size()==count and number==count:
		var elapsed := 0.0
		var hits := 0
		var fuses := 0
		for s in scores.values():
			elapsed += s[0]
			hits += s[1]
			fuses += s[2]
		finish_text.text += "\n\nALL FOUR    /    %s\n%s     %d / %d fuses" % [format_time(elapsed),Tour.hits(hits),fuses,count]
	finish_card.show()

func restart_level():
	get_tree().call_deferred("reload_current_scene")

func advance():
	if level_finished:
		Tour.go(self,number+1 if number<Tour.SCENES.size() else 1)

func _unhandled_key_input(event):
	if event is InputEventKey and event.keycode == KEY_J and not event.echo:
		jump_held = event.pressed
	if not (event is InputEventKey and event.pressed and not event.echo): return
	if event.keycode == KEY_R:
		restart_level()
	elif level_finished:
		if event.keycode in [KEY_ENTER,KEY_KP_ENTER]: advance()
	elif not level_started:
		if event.keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]: begin_level()
	elif respawn_delay <= 0:
		match event.keycode:
			KEY_J: request_jump()
			KEY_SPACE: play_action()
			KEY_B: reset_ball()
			_:
				if event.keycode >= KEY_1 and event.keycode <= KEY_8:
					select_hero(event.keycode-KEY_1)
