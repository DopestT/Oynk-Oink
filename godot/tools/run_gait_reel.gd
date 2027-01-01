extends SceneTree
# All eight pigs running side by side at the runner's speed, seen from the side
# over striped planks, so a foot that slides shows against the stripes.
#   xvfb-run -a godot --rendering-driver opengl3 --path godot --resolution 1600x900 \
#     --write-movie /tmp/gait.avi --fixed-fps 30 --script res://tools/run_gait_reel.gd
#   add -- --still /tmp/gait to save a few pictures instead.
const NAMES := ["Oynk","Porkchop","Glitch","Penny","Snort","Truffle","Nibbles","Grumble"]
const RunGait = preload("res://three/run_gait.gd")
const Gear = preload("res://three/runner_gear.gd")
const SPEED := 8.0
var pigs := []
var gaits := []
var cam: Camera3D
var t := 0.0
var still := ""
var shots := 0
var focus := -1

func _initialize(): go.call_deferred()

func go():
	var args := OS.get_cmdline_user_args()
	if "--still" in args: still = args[args.find("--still")+1]
	if "--pig" in args: focus = int(args[args.find("--pig")+1])
	if still != "": DirAccess.make_dir_recursive_absolute(still)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("2b2440")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("c8c0e8")
	env.environment.ambient_light_energy = 0.7
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45,60,0)
	root.add_child(sun)
	var light := StandardMaterial3D.new()
	light.albedo_color = Color("8d87a8")
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color("5b5577")
	for i in range(8):
		var row := i/4
		var col := i%4
		var base := Vector3(0, 2.2 - row*2.4, col*2.9 - 4.35)
		# A striped plank under each pig, 50 cm stripes, long enough for the clip.
		for k in range(150 if col == 0 else 0):
			var m := MeshInstance3D.new()
			var b := BoxMesh.new()
			b.size = Vector3(0.9, 0.08, 0.5)
			m.mesh = b
			m.material_override = light if k%2 == 0 else dark
			m.position = base + Vector3(0, -0.04, k*0.5 - 1.0)
			root.add_child(m)
		var s: Node3D = load("res://art/%s.glb" % NAMES[i]).instantiate()
		root.add_child(s)
		s.position = base
		Gear.strip(s, i)
		var anim := s.find_child("AnimationPlayer",true,false) as AnimationPlayer
		anim.get_animation("Idle").loop_mode = Animation.LOOP_LINEAR
		anim.play("Idle")
		var rig := s.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
		var g = RunGait.new()
		g.bind(rig, i)
		g.phase = 0.13*i
		var label := Label3D.new()
		label.text = NAMES[i]
		label.font_size = 64
		label.pixel_size = 0.004
		label.position = Vector3(-0.6, 1.55, 0)
		label.rotation.y = -PI*0.5
		s.add_child(label)
		pigs.append(s)
		gaits.append(g)
	cam = Camera3D.new()
	root.add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 7.4
	cam.rotation.y = -PI*0.5
	process_frame.connect(tick)

func tick():
	var dt := 1.0/30.0
	t += dt
	for i in range(8):
		var s: Node3D = pigs[i]
		s.position.z += SPEED*dt
		gaits[i].sample(dt, SPEED, 0.0, true, 0.0, false)
	if focus >= 0:
		cam.size = 2.8
		cam.position = Vector3(-10, 0.0, 0.0) + (pigs[focus] as Node3D).position + Vector3(0, 0.75, 0)
	else:
		cam.position = Vector3(-10, 1.25, (pigs[0] as Node3D).position.z + 4.35)
	if still != "" and t > 1.0 and shots < 8 and fmod(t, 0.0334) < dt:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/gait-%d.png" % [still, shots])
		shots += 1
	if t > (1.8 if still != "" else 5.0): quit()
