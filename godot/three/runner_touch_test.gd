extends "res://three/route.gd"
# One-thumb controls on the Power Plant runner: a tap starts the run, a swipe
# right and left changes lane, a tap jumps and a swipe down does the special.

func touch(at: Vector2, down: bool):
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.position = at
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()
	await physics_frame

func drag(from: Vector2, to: Vector2):
	await touch(from, true)
	for k in range(1, 6):
		var e := InputEventScreenDrag.new()
		e.index = 0
		e.position = from.lerp(to, k/5.0)
		Input.parse_input_event(e)
		Input.flush_buffered_events()
		await physics_frame
	await touch(to, false)

func run():
	await load_scene("res://three/plant_runner.tscn")
	var mid := Vector2(640, 400)
	await touch(mid, true)
	await touch(mid, false)
	expect(p.level_started, "a tap starts the run")
	await linger(0.5)
	expect(p.hero.position.z < 12.0, "the pig runs by itself")
	await drag(mid, mid + Vector2(120, 0))
	expect(p.lane == 1, "swipe right changes lane")
	await drag(mid, mid + Vector2(-120, 0))
	await drag(mid, mid + Vector2(-120, 0))
	expect(p.lane == -1, "swipe left twice reaches the left lane")
	await touch(mid, true)
	await touch(mid, false)
	await linger(0.15)
	expect(not p.on_ground, "a tap jumps")
	await linger(0.8)
	var before: float = p.special_cool
	await drag(mid, mid + Vector2(0, 120))
	expect(p.special_cool > 0.0 and before == 0.0, "swipe down does the special")
	expect(not p.hud.pad.visible, "no stick on screen in the runner")
	print("TOUCH_FAILURES=", failures)
	quit(1 if failures else 0)
