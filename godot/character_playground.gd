extends Node3D
const NAMES = ["Oynk","Porkchop","Glitch","Penny","Snort","Truffle","Nibbles","Grumble"]
const WALK_SPEED := 4.05
const SPRINT_SPEED := 6.25
const CrewMotion = preload("res://crew_motion.gd")
var gait: CrewMotion
var move_velocity := Vector3.ZERO
var turn_rate := 0.0
var action_facing := Vector3.ZERO
var hero: Node3D
var anim: AnimationPlayer
var camera: Camera3D
var selected := 0
var touch_dir := Vector2.ZERO
var sprint_enabled := false
var sprint_button: Button
var direction_buttons: Array[Button] = []
var action_time := 0.0
var status: Label
var practice_ball: RigidBody3D
var puzzle_gate: AnimatableBody3D
var pressure_pad: MeshInstance3D
var pad_active := false
# After a respawn the arrow that was held is ignored until it is let go,
# changed, or this runs out, so a pig never walks straight back off the edge.
var parked := Vector2.ZERO
var parked_left := 0.0
func _ready():
	var floor_mesh = MeshInstance3D.new()
	var plane = PlaneMesh.new()
	plane.size = Vector2(40,40)
	floor_mesh.mesh = plane
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color("529b83")
	floor_mesh.material_override = mat
	add_child(floor_mesh)
	var light = DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-55,-35,0)
	light.shadow_enabled = true
	add_child(light)
	var env = WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("b6d9ee")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.8
	add_child(env)
	camera = Camera3D.new()
	add_child(camera)
	camera.current = true
	var ui = CanvasLayer.new()
	add_child(ui)
	var panel = VBoxContainer.new()
	ui.add_child(panel)
	panel.position = Vector2(16,16)
	status = Label.new()
	panel.add_child(status)
	var selector = HBoxContainer.new()
	panel.add_child(selector)
	for i in range(NAMES.size()):
		var b = Button.new()
		b.text = NAMES[i]
		b.custom_minimum_size = Vector2(90,48)
		selector.add_child(b)
		b.pressed.connect(select_hero.bind(i))
	var controls = HBoxContainer.new()
	panel.add_child(controls)
	for pair in [["Left",Vector2(-1,0)],["Forward",Vector2(0,-1)],["Back",Vector2(0,1)],["Right",Vector2(1,0)]]:
		var b = Button.new()
		b.text = pair[0]
		b.custom_minimum_size = Vector2(100,60)
		controls.add_child(b)
		direction_buttons.append(b)
		b.button_down.connect(func(): touch_dir = pair[1])
		b.button_up.connect(func(): touch_dir = Vector2.ZERO)
	var sprint = Button.new()
	sprint_button = sprint
	sprint.text = "Sprint"
	sprint.toggle_mode = true
	controls.add_child(sprint)
	sprint.toggled.connect(func(active): sprint_enabled = active)
	var act = Button.new()
	act.text = "Action"
	controls.add_child(act)
	act.pressed.connect(play_action)
	var reset = Button.new()
	reset.text = "Reset Ball"
	controls.add_child(reset)
	reset.pressed.connect(reset_ball)
	var ground = StaticBody3D.new()
	var ground_shape = CollisionShape3D.new()
	ground_shape.shape = BoxShape3D.new()
	ground_shape.shape.size = Vector3(40,0.2,40)
	ground.position.y = -0.1
	ground.add_child(ground_shape)
	add_child(ground)
	practice_ball = RigidBody3D.new()
	var ball_shape = CollisionShape3D.new()
	ball_shape.shape = SphereShape3D.new()
	ball_shape.shape.radius = 0.4
	practice_ball.add_child(ball_shape)
	var ball_mesh = MeshInstance3D.new()
	ball_mesh.mesh = SphereMesh.new()
	ball_mesh.mesh.radius = 0.4
	ball_mesh.mesh.height = 0.8
	var ball_mat = StandardMaterial3D.new()
	ball_mat.albedo_color = Color("efb43d")
	ball_mesh.material_override = ball_mat
	practice_ball.add_child(ball_mesh)
	practice_ball.position = Vector3(0,0.5,2)
	add_child(practice_ball)
	build_mechanism()
	select_hero(0)
# Models stay in memory after the first use, so switching never waits on disk.
func crew_model(i: int) -> PackedScene:
	var root := get_tree().root
	var kept: Dictionary = root.get_meta(&"crew_models",{})
	if not kept.has(i):
		kept[i] = load("res://art/%s.glb" % NAMES[i])
		root.set_meta(&"crew_models",kept)
	return kept[i]

# Load the rest of the crew one per frame while the start card is up.
func warm_up():
	for i in range(NAMES.size()):
		await get_tree().process_frame
		if not is_inside_tree(): return
		crew_model(i)

func key_direction() -> Vector2:
	return Input.get_vector("ui_left","ui_right","ui_up","ui_down")

func park_input():
	parked = key_direction()
	parked_left = 0.7 if parked != Vector2.ZERO else 0.0

func select_hero(i: int):
	# A held arrow key keeps its speed through the switch. Touch lets go.
	var pace := move_velocity if key_direction() != Vector2.ZERO else Vector3.ZERO
	reset_movement_input()
	move_velocity = pace
	var stride := gait
	var yaw := hero.rotation.y if is_instance_valid(hero) else 0.0
	var pos = hero.position if is_instance_valid(hero) else Vector3.ZERO
	if is_instance_valid(hero):
		hero.queue_free()
	selected = i
	hero = crew_model(i).instantiate()
	add_child(hero)
	hero.position = pos
	hero.rotation.y = yaw
	anim = hero.find_child("AnimationPlayer",true,false) as AnimationPlayer
	var rig := hero.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	gait = CrewMotion.new()
	gait.bind(rig,anim,i)
	if is_instance_valid(stride): gait.carry_on(stride)
	action_time = 0
	status.text = NAMES[i] + " | Arrows: move | Shift: sprint | Space: action"
	play_loop("Idle")
func play_loop(clip: String):
	if anim and anim.has_animation(clip) and anim.current_animation != clip:
		anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
		anim.play(clip,0.12)
		if clip=="Walk" and gait: anim.seek(gait.phase*anim.current_animation_length,false)
func play_action():
	if not anim: return
	anim.speed_scale = 1.0
	var signature = ["Kick","Smash","Link","Redirect","Pulse","MagPull","Dive","Rewind"][selected]
	for clip in [signature]:
		if anim.has_animation(clip):
			anim.play(clip,0.1)
			action_time = anim.get_animation(clip).length
			status.text = NAMES[selected] + " | " + clip
			if selected in [0,1] and is_instance_valid(practice_ball):
				var offset = practice_ball.position - hero.position
				if offset.length() < 2.5:
					practice_ball.apply_central_impulse(offset.normalized() * (5.5 if selected == 0 else 9.0))
			if selected == 3 and is_instance_valid(practice_ball):
				if hero.position.distance_to(practice_ball.position) < 2.5:
					var direction = Vector3(sin(hero.rotation.y), 0, cos(hero.rotation.y))
					practice_ball.linear_velocity = direction * 5.0
			if selected == 4 and is_instance_valid(practice_ball):
				var wave = practice_ball.position - hero.position
				wave.y = 0
				if wave.length() > 0.1 and wave.length() < 5.0:
					practice_ball.apply_central_impulse(wave.normalized() * 7.0 * (1.0 - wave.length()/5.0))
			if selected == 5 and is_instance_valid(practice_ball):
				var pull = hero.position - practice_ball.position
				pull.y = 0
				if pull.length() > 0.5 and pull.length() < 8.0:
					practice_ball.apply_central_impulse(pull.normalized() * 6.0)
			return
func _unhandled_key_input(event):
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_SPACE:
		play_action()
# How far to move a pig at `at` so it clears a round prop. A head-on walk
# drifts to one side, so the pig rounds the prop instead of sticking to it.
static func clear_of(at: Vector3, base: Vector3, radius: float, height: float, going: Vector3) -> Vector3:
	if at.y > base.y+height-0.15 or at.y < base.y-1.4: return Vector3.ZERO
	var away := (at-base).slide(Vector3.UP)
	var overlap := radius-away.length()
	if overlap <= 0.0: return Vector3.ZERO
	var out := away.normalized() if away.length() > 0.001 else Vector3.RIGHT
	var side := out.cross(Vector3.UP)
	if going.length() > 0.5 and out.dot(going.normalized()) < -0.97:
		out = (out+side*(0.35 if side.dot(going) >= 0.0 else -0.35)).normalized()
	return out*overlap

# Integral of a constant-rate change followed by constant velocity.
func ramp_distance(v: Vector3, goal: Vector3, rate: float, dt: float) -> Vector3:
	var time := minf(dt,v.distance_to(goal)/rate)
	return (v+v.move_toward(goal,rate*dt))*0.5*time + goal*(dt-time)

func travel(delta: float):
	var keys := key_direction()
	if parked_left > 0.0:
		parked_left -= delta
		if keys.distance_to(parked) < 0.2: keys = Vector2.ZERO
		else: parked_left = 0.0
	var axis := (keys+touch_dir).limit_length()
	var sprinting := sprint_enabled or Input.is_physical_key_pressed(KEY_SHIFT)
	var goal := Vector3(axis.x,0,axis.y)*(SPRINT_SPEED if sprinting else WALK_SPEED)
	# Brake sideways independently. Turning a corner must not carry the
	# old heading into the next platform, even at high render rates.
	var axis3 := goal.normalized()
	var along := axis3*move_velocity.dot(axis3)
	var across := move_velocity-along
	var rate := 76.0 if goal.dot(along)<0 else (55.0 if goal.length()<along.length() else 36.0)
	const BRAKE := 135.0
	hero.position += ramp_distance(along,goal,rate,delta) + ramp_distance(across,Vector3.ZERO,BRAKE,delta)
	move_velocity = along.move_toward(goal,rate*delta) + across.move_toward(Vector3.ZERO,BRAKE*delta)
	hero.position.x = clampf(hero.position.x,-18,18)
	hero.position.z = clampf(hero.position.z,-18,18)
	# Keep the impulse immediate. Turn towards the original shot direction
	# with the walking turn limit, and give steering priority on the next input.
	if goal.length_squared() > 0.01 or action_time <= 0.0:
		action_facing = Vector3.ZERO
	var facing := goal if action_facing.is_zero_approx() else action_facing
	turn_rate = 0.0
	if facing.length_squared()>0.01:
		var diff := angle_difference(hero.rotation.y,atan2(facing.x,facing.z))
		var angle := clampf(diff*(1.0-exp(-27.0*delta)),-19.5*delta,19.5*delta)
		hero.rotation.y += angle
		turn_rate = angle/maxf(0.001,delta)

func pose_after_move(delta: float, distance: Vector3, floor_contact: bool, vertical: float):
	var speed := minf(SPRINT_SPEED, Vector2(distance.x,distance.z).length()/maxf(delta,0.001))
	action_time = maxf(0.0,action_time-delta)
	if action_time<=0:
		var walking := speed>0.06 and floor_contact and not move_velocity.is_zero_approx()
		play_loop("Walk" if walking else "Idle")
		anim.speed_scale = 1.0
	if gait:
		gait.sample(delta,speed,turn_rate,floor_contact,vertical,action_time>0,WALK_SPEED,SPRINT_SPEED)
		if action_time<=0 and anim.current_animation=="Walk":
			anim.speed_scale = speed*anim.current_animation_length/gait.reach

func _process(delta):
	if not is_instance_valid(hero): return
	var origin := hero.position
	travel(delta)
	pose_after_move(delta,hero.position-origin,true,0)
	camera.position = hero.position + Vector3(0,4,7)
	camera.look_at(hero.position+Vector3(0,0.8,0))

func reset_movement_input():
	move_velocity = Vector3.ZERO
	action_facing = Vector3.ZERO
	turn_rate = 0.0
	touch_dir = Vector2.ZERO
	sprint_enabled = false
	if is_instance_valid(sprint_button):
		sprint_button.set_pressed_no_signal(false)
	for button in direction_buttons:
		if is_instance_valid(button):
			button.set_pressed_no_signal(false)

func _notification(what: int):
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		reset_movement_input()

func reset_ball():
	reset_movement_input()
	practice_ball.linear_velocity = Vector3.ZERO
	practice_ball.angular_velocity = Vector3.ZERO
	practice_ball.position = hero.position + Vector3(0,0.5,2)
	practice_ball.sleeping = false

func build_mechanism():
	pressure_pad = MeshInstance3D.new()
	var pad_mesh = BoxMesh.new()
	pad_mesh.size = Vector3(1.8,0.12,1.8)
	pressure_pad.mesh = pad_mesh
	pressure_pad.position = Vector3(0,0.06,6)
	var material = StandardMaterial3D.new()
	material.albedo_color = Color("555c66")
	pressure_pad.material_override = material
	add_child(pressure_pad)
	puzzle_gate = AnimatableBody3D.new()
	puzzle_gate.position = Vector3(0,1,9)
	var shape = CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(4,2,0.5)
	puzzle_gate.add_child(shape)
	var mesh = MeshInstance3D.new()
	mesh.mesh = BoxMesh.new()
	mesh.mesh.size = shape.shape.size
	puzzle_gate.add_child(mesh)
	add_child(puzzle_gate)
func _physics_process(delta):
	if not is_instance_valid(pressure_pad): return
	var offset = practice_ball.position - pressure_pad.position
	pad_active = absf(offset.x) < 0.9 and absf(offset.z) < 0.9 and offset.y < 0.9
	pressure_pad.material_override.albedo_color = Color("45d477") if pad_active else Color("555c66")
	puzzle_gate.position.y = move_toward(puzzle_gate.position.y, 3.5 if gate_unlocked() else 1.0, delta * 2.0)

func gate_unlocked() -> bool:
	return pad_active
