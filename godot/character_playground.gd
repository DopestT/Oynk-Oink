extends Node3D
const NAMES = ["Oynk","Porkchop","Glitch","Penny","Snort","Truffle","Nibbles","Grumble"]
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
func select_hero(i: int):
	reset_movement_input()
	var pos = hero.position if is_instance_valid(hero) else Vector3.ZERO
	if is_instance_valid(hero):
		hero.queue_free()
	selected = i
	hero = load("res://art/%s.glb" % NAMES[i]).instantiate()
	add_child(hero)
	hero.position = pos
	anim = hero.find_child("AnimationPlayer",true,false) as AnimationPlayer
	action_time = 0
	status.text = NAMES[i] + " | Arrows: move | Shift: sprint | Space: action"
	play_loop("Idle")
func play_loop(clip: String):
	if anim and anim.has_animation(clip) and anim.current_animation != clip:
		anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
		anim.play(clip,0.12)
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
func _process(delta):
	if not is_instance_valid(hero): return
	var d = Input.get_vector("ui_left","ui_right","ui_up","ui_down") + touch_dir
	d = d.limit_length()
	var moving = Vector3(d.x,0,d.y)
	var running = sprint_enabled or Input.is_physical_key_pressed(KEY_SHIFT)
	hero.position += moving * (5.4 if running else 3.0) * delta
	hero.position.x = clampf(hero.position.x,-18,18)
	hero.position.z = clampf(hero.position.z,-18,18)
	if moving.length() > 0.05:
		hero.rotation.y = lerp_angle(hero.rotation.y,atan2(moving.x,moving.z),minf(delta*12,1))
	action_time = maxf(0,action_time-delta)
	if action_time == 0:
		var clip = "Idle"
		if moving.length() > 0.05:
			clip = "Run" if running and anim.has_animation("Run") else "Walk"
		play_loop(clip)
		anim.speed_scale = 1.65 if running and clip == "Walk" else 1.0
	camera.position = hero.position + Vector3(0,4,7)
	camera.look_at(hero.position+Vector3(0,0.8,0))

func reset_movement_input():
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
