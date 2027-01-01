extends SceneTree
# Pictures of the rebuilt Morning Rush at a few points along the run.
#   xvfb-run -a godot --rendering-driver opengl3 --path godot --resolution 1280x800 \
#     --script res://tools/run_shots.gd -- /tmp/shots tag [scene]
# A rebuilt level other than Morning Rush lists its own spots in shot_spots().
const SPOTS := [
	["start", Vector3(0,0,13.0), 0.0, false],
	["gaps", Vector3(0.0,0,5.0), 0.0, false],
	["magnet", Vector3(-1.0,1.2,-13.4), 0.0, false],
	["crossing", Vector3(0.6,1.2,-31.5), 3.1, false],
	["wings", Vector3(-1.2,0,-49.0), 0.0, false],
	["flight", Vector3(-3.6,5.4,-59.0), 0.0, true],
	["billboard", Vector3(-5.4,6.6,-63.0), 0.0, true],
	["sign", Vector3(0.6,3.2,-65.2), 0.0, false],
	["finish", Vector3(0.6,0,-93.5), 0.0, false],
]

func _initialize():
	run.call_deferred()

func run():
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "user://shots"
	var tag: String = args[1] if args.size() > 1 else "run"
	DirAccess.make_dir_recursive_absolute(out)
	var started := Time.get_ticks_msec()
	var scene: String = args[2] if args.size() > 2 else "res://three/rush_run.tscn"
	var level: Node = load(scene).instantiate()
	root.add_child(level)
	await process_frame
	print("LOAD_MS ", Time.get_ticks_msec()-started)
	current_scene = level
	for i in range(10): await process_frame
	level.begin_level()
	for i in range(20): await physics_frame
	var spots: Array = level.shot_spots() if level.has_method("shot_spots") else SPOTS
	var name := scene.get_file().get_basename()
	for s in spots:
		var at: Vector3 = s[1]
		level.walker.position = at
		level.walker.velocity = Vector3.ZERO
		level.hero.position = at
		level.hero.rotation.y = PI
		if "tram_clock" in level: level.tram_clock = s[2]
		elif "clock" in level: level.clock = s[2]
		level.fly_left = 0.0
		level.wings.hide()
		if s.size() > 5 and level.selected != s[5]: level.select_hero(s[5])
		if s.size() > 4 and level.has_method("shot_state"): level.shot_state(s[4])
		if s[3]:
			level.fly_left = 6.0
			level.wings.show()
			level.walker.velocity = Vector3(0,2.0,0)
		level.frame(0.0, true)
		for i in range(6 if s[3] else 30): await physics_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s-%s-%s.png" % [out, name, s[0], tag])
		print("SHOT ", s[0], " draws=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			" tris=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	quit()
