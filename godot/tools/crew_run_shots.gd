extends SceneTree
# Pictures of all eight pigs mid-stride, from the side and from behind.
#   xvfb-run -a godot --rendering-driver opengl3 --path godot --resolution 1600x500 \
#     --script res://tools/crew_run_shots.gd -- /tmp/crew tag
const NAMES := ["Oynk","Porkchop","Glitch","Penny","Snort","Truffle","Nibbles","Grumble"]
func _initialize(): go.call_deferred()
func go():
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "/tmp/crew"
	var tag: String = args[1] if args.size() > 1 else "a"
	var hide_parts: bool = "--runner" in args
	DirAccess.make_dir_recursive_absolute(out)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("2b2440")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("c8c0e8")
	env.environment.ambient_light_energy = 0.6
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40,-30,0)
	root.add_child(sun)
	var pigs := []
	for i in range(8):
		var s: Node3D = load("res://art/%s.glb" % NAMES[i]).instantiate()
		root.add_child(s)
		s.position = Vector3((i-3.5)*1.9, 0, 0)
		if hide_parts:
			var Runner = load("res://three/runner_gear.gd")
			Runner.strip(s, i)
		var anim := s.find_child("AnimationPlayer",true,false) as AnimationPlayer
		anim.get_animation("Walk").loop_mode = Animation.LOOP_LINEAR
		anim.play("Walk")
		anim.speed_scale = 1.6
		pigs.append(s)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.fov = 40
	for view in [["side", Vector3(0,1.2,16.0), PI*0.5], ["back", Vector3(0,1.6,16.0), PI], ["front", Vector3(0,1.3,16.0), 0.0]]:
		for p in pigs: p.rotation.y = view[2]
		cam.position = view[1]
		cam.look_at(Vector3(0,0.9,0))
		for k in range(2):
			for f in range(12 + k*9): await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/crew-%s-%d-%s.png" % [out, view[0], k, tag])
	quit()
