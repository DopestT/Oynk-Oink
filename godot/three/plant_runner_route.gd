extends "res://three/route.gd"
# Runs the Power Plant runner start to finish with lane, jump and action
# presses only, the way a player would. With --bonus it also takes the wings
# up to the billboard roof for the fuse.
const Runner = preload("res://three/plant_runner.gd")

var done := {}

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

func to_lane(l: int):
	while p.lane < l: await press(KEY_RIGHT)
	while p.lane > l: await press(KEY_LEFT)

# Each plan line: [z where it happens, what to do, value].
func plan() -> Array:
	var steps := [
		[-17.4, "act"], [-26.0, "jump"], [-35.2, "jump"],
		[-59.0, "act"],
		[-89.0, "lane", 1], [-97.2, "lane", -1], [-104.2, "lane", 0], [-111.2, "lane", -1],
		[-120.2, "jump"], [-128.0, "lane", 0], [-139.6, "act"],
		[-165.4, "act"],
		[-171.0, "drone", 0], [-183.0, "drone", 1], [-195.0, "drone", 2],
	]
	if bonus:
		steps += [[-203.0, "lane", -1], [-207.0, "fly"], [-256.8, "lane", 0],
			[-262.0, "jump"], [-268.4, "jump"]]
	else:
		steps += [[-203.0, "lane", 1], [-210.2, "jump"], [-232.0, "lane", -1], [-250.4, "jump"],
			[-257.5, "lane", 0], [-262.0, "jump"], [-268.4, "jump"]]
	steps += [[-281.6, "wall"], [-286.2, "jump"]]
	return steps

func run():
	await load_scene("res://three/plant_runner.tscn")
	await shot("runner-title")
	expect(p.selected == 5, "Truffle starts the run")
	await tap(KEY_ENTER)
	expect(p.level_started, "run started")
	var steps := plan()
	var i := 0
	var flying := false
	var clock := 0.0
	var respawns := 0
	var last_z := 99.0
	while not p.level_finished and clock < 120.0:
		await physics_frame
		clock += 1.0/Engine.physics_ticks_per_second
		var z: float = p.hero.position.z
		if z > last_z + 3.0:
			# Sent back to a checkpoint: pick the plan up again from there.
			respawns += 1
			i = 0
			while i < steps.size() and steps[i][0] > z: i += 1
			flying = false
		last_z = z
		if flying:
			if p.fly_left <= 0.0: flying = false
			elif p.hero.position.y < Runner.ROOF_Y + 0.6 and z > Runner.ROOF[0] - 1.0 and p.walker.velocity.y < 1.0:
				await press(KEY_J)
		if i >= steps.size() or z > steps[i][0]: continue
		var s: Array = steps[i]
		i += 1
		match s[1]:
			"act": await press(KEY_SPACE)
			"wall":
				# Porkchop smashes the brick wall twice; the run waits at it.
				expect(p.selected == 1, "Porkchop tagged in for the wall")
				await press(KEY_SPACE)
				expect(p.wall_hits == 1 and p.wall_up(), "one smash only cracks the wall")
				await wait_for(func(): return p.wall_ready <= 0.0, 1.0)
				await linger(0.1)
				await press(KEY_SPACE)
				expect(not p.wall_up(), "the second smash brings it down")
			"jump": await press(KEY_J)
			"lane": await to_lane(s[2])
			"fly":
				expect(p.fly_left > 0.0, "wings on")
				flying = true
				await press(KEY_J)
			"drone":
				# Pick a lane the drone won't be watching when the pig gets there.
				var dz: float = Runner.DRONE_ZS[s[2]]
				var arrive: float = p.clock + (z - dz)/Runner.RUN_SPEED
				var saved: float = p.clock
				p.clock = arrive
				var watched: int = p.drone_lane(s[2])
				p.clock = saved
				if watched == p.lane: await to_lane(0 if p.lane != 0 else 1)
	expect(p.level_finished, "reached the exit yard")
	expect(p.damage_count == 0, "no hits on a clean run (%d)" % p.damage_count)
	expect(p.step == 3, "all four parts done")
	if bonus: expect(p.secret_found, "fuse from the billboard roof")
	print("FINISH=", p.finish_text.text.replace("\n"," | ") if p.level_finished else "not finished at z %.1f" % p.hero.position.z)
	print("RUN_FAILURES=", failures)
	quit(1 if failures else 0)
