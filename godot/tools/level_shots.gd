extends SceneTree
# Renders a gameplay frame and an overview frame of each level to PNG.
# Run with a real renderer (not --headless), for example under xvfb-run:
#   godot --path godot --script res://tools/level_shots.gd -- /tmp/shots before
const LEVELS := {"1-power-plant":"res://three/plant.tscn","2-service-alley":"res://three/alley.tscn",
	"3-morning-rush":"res://three/rush.tscn","4-festival-square":"res://three/festival.tscn"}

func _initialize():
	run.call_deferred()

func run():
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "user://shots"
	var tag: String = args[1] if args.size() > 1 else "shot"
	DirAccess.make_dir_recursive_absolute(out)
	for key in LEVELS:
		var level: Node = load(LEVELS[key]).instantiate()
		root.add_child(level)
		current_scene = level
		for i in range(10): await process_frame
		if level.has_method("begin_level"): level.begin_level()
		else:
			var press := InputEventKey.new()
			press.keycode = KEY_ENTER
			press.pressed = true
			Input.parse_input_event(press)
		for i in range(150): await physics_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s-%s-play.png" % [out,key,tag])
		print("RINFO %s draws=%d objects=%d prims=%d" % [key,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
		var eye := Camera3D.new()
		level.add_child(eye)
		eye.fov = 55
		eye.position = Vector3(9,9.5,19)
		eye.look_at(Vector3(-1,0,-2))
		eye.current = true
		for i in range(6): await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s-%s-wide.png" % [out,key,tag])
		eye.position = Vector3(2,3.5,14)
		eye.look_at(Vector3(-2,7,-40))
		for i in range(4): await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s-%s-sky.png" % [out,key,tag])
		print("SHOT ",key)
		level.queue_free()
		for i in range(4): await process_frame
	quit()
