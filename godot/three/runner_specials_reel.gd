extends "res://three/route.gd"
# Shows each pig's special on the Power Plant runner, one after another, and
# checks that each one does what it says. Record it with --write-movie.
const Runner = preload("res://three/plant_runner.gd")

var only := -1
var hits := 0

func press(k: Key):
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = true
	Input.parse_input_event(e)
	Input.flush_buffered_events()
	await physics_frame
	e = e.duplicate()
	e.pressed = false
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func place(pig: int, z: float, lane: int):
	for c in p.crates:
		(c as Node3D).visible = true
	for pp in p.pipes:
		(pp[2] as Node3D).visible = true
	p.select_hero(pig)
	p.lane = lane
	var at := Vector3(p.lane_x(z, lane), p.ground(z), z)
	p.walker.position = at
	p.hero.position = at
	p.walker.velocity = Vector3.ZERO
	p.checkpoint = at
	p.special_cool = 0.0
	p.hero.reset_physics_interpolation()
	p.frame(0.0, true)
	p.camera.reset_physics_interpolation()
	p.tell("%s:  %s" % [p.NAMES[pig], p.SPECIALS[pig]])
	hits = p.damage_count
	await linger(0.2)

func until_z(z: float):
	await wait_for(func(): return p.hero.position.z <= z, 3.0)

func crate_at(z: float, lane: int) -> StaticBody3D:
	for c in p.crates:
		var b: StaticBody3D = c
		if absf(b.position.z - z) < 0.5 and absf(b.position.x - p.lane_x(z, lane)) < 0.5: return b
	return null

func pipe_at(z: float) -> Node3D:
	for pp in p.pipes:
		if absf(pp[0] - z) < 0.5: return pp[2]
	return null

func run():
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a.begins_with("--only="): only = int(a.substr(7))
	await load_scene("res://three/plant_runner.tscn")
	await tap(KEY_ENTER)
	p.shot_state(2)
	var order := [5, 6, 0, 2, 3, 4, 7, 1] if only < 0 else [only]
	for pig: int in order:
		match pig:
			5:
				await place(5, 14.0, 0)
				await until_z(10.0)
				var before: int = p.energy_tokens
				await press(KEY_SPACE)
				await linger(0.6)
				expect(p.energy_tokens > before, "Truffle's magnet pulls in energy")
				await linger(0.9)
			6:
				await place(6, -20.5, 1)
				await until_z(-25.6)
				await press(KEY_SPACE)
				await linger(0.5)
				expect(p.hero.position.y > 1.5, "Nibbles' propeller lifts him")
				await linger(1.0)
				expect(p.damage_count == hits, "and over the pipe")
			0:
				await place(0, -126.5, -1)
				var c := crate_at(-133.0, -1)
				await until_z(-128.4)
				await press(KEY_SPACE)
				await linger(0.3)
				expect(c != null and not c.visible, "Oynk's rocket kick sends the crate flying")
				await linger(1.2)
			2:
				await place(2, -116.8, 0)
				await until_z(-119.6)
				await press(KEY_SPACE)
				await linger(0.2)
				expect(p.hero.position.z < -123.0 and p.damage_count == hits, "Glitch blinks through the pipe")
				await linger(1.2)
			3:
				await place(3, -204.5, 1)
				await until_z(-208.6)
				await press(KEY_SPACE)
				await linger(0.4)
				expect(p.hero.position.y > 2.0, "Penny's spring pad throws her up")
				await linger(1.2)
				expect(p.damage_count == hits, "and over the pipe")
			4:
				await place(4, 0.0, 0)
				var c2 := crate_at(-10.0, -1)
				var c3 := crate_at(-14.0, 1)
				await until_z(-3.4)
				await press(KEY_SPACE)
				await linger(0.3)
				expect(c2 != null and not c2.visible and c3 != null and not c3.visible, "Snort's sound blast clears the path")
				await linger(1.2)
			7:
				p.invincible = 4.0
				await place(7, -166.0, 0)
				await until_z(-168.5)
				await press(KEY_SPACE)
				await linger(0.3)
				expect(Engine.time_scale < 0.9, "Grumble slows time")
				await linger(1.6)
			1:
				await place(1, -40.5, 0)
				var left := crate_at(-46.0, -1)
				var right := crate_at(-46.0, 1)
				await until_z(-43.0)
				await press(KEY_SPACE)
				await linger(0.3)
				expect(left != null and not left.visible and right != null and not right.visible, "Porkchop's ground smash shatters the crates either side")
				await linger(0.8)
				await place(1, -277.5, 0)
				await wait_for(func(): return p.pace < 0.5 and p.hero.position.z < -282.0, 3.0)
				expect(p.wall_up(), "the brick wall holds the run")
				await linger(0.3)
				await press(KEY_SPACE)
				expect(p.wall_hits == 1 and p.wall_up(), "one smash cracks the wall")
				await linger(0.6)
				await press(KEY_SPACE)
				expect(not p.wall_up(), "the second brings it down")
				await until_z(-286.2)
				await press(KEY_J)
				await linger(1.0)
				expect(p.hero.position.z < Runner.WALL_Z - 5.0 and p.damage_count == hits, "Porkchop runs on through")
	Engine.time_scale = 1.0
	print("REEL_FAILURES=", failures)
	quit(1 if failures else 0)
